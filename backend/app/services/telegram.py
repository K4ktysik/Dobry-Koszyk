"""Telegram Mini App sign-in: checks the `initData` string Telegram gives the web app.

https://core.telegram.org/bots/webapps#validating-data-received-via-the-mini-app — the data is signed with
HMAC-SHA256 using the key HMAC-SHA256("WebAppData", bot_token). Only the server knows the bot token, so a valid
signature proves Telegram issued the data for this user."""

import hashlib
import hmac
import json
import logging
from datetime import datetime
from urllib.parse import parse_qsl


class InvalidInitData(ValueError):
    pass


def _secret(bot_token: str) -> bytes:
    return hmac.new(b"WebAppData", bot_token.encode(), hashlib.sha256).digest()


def sign_init_data(fields: dict[str, str], bot_token: str) -> str:
    """Builds a signed initData string (what Telegram does). Used by tests and local development."""
    from urllib.parse import urlencode

    check = "\n".join(f"{k}={v}" for k, v in sorted(fields.items()))
    h = hmac.new(_secret(bot_token), check.encode(), hashlib.sha256).hexdigest()
    return urlencode({**fields, "hash": h})


def verify_init_data(init_data: str, bot_token: str, now: datetime, max_age_seconds: int) -> dict:
    """Returns the Telegram user ({id, first_name, username, language_code, ...}) or raises InvalidInitData."""
    try:
        pairs = parse_qsl(init_data, keep_blank_values=True, strict_parsing=True)
    except ValueError as e:
        raise InvalidInitData("malformed") from e
    fields = dict(pairs)
    if len(fields) != len(pairs):
        raise InvalidInitData("duplicate field")
    received = fields.pop("hash", None)
    if not received:
        raise InvalidInitData("no hash")
    check = "\n".join(f"{k}={v}" for k, v in sorted(fields.items()))
    expected = hmac.new(_secret(bot_token), check.encode(), hashlib.sha256).hexdigest()
    if not hmac.compare_digest(expected, received):
        raise InvalidInitData("bad signature")
    try:
        auth_date = int(fields.get("auth_date", ""))
    except ValueError as e:
        raise InvalidInitData("no auth_date") from e
    age = now.timestamp() - auth_date
    if age > max_age_seconds or age < -300:
        raise InvalidInitData("expired")
    try:
        user = json.loads(fields.get("user", ""))
    except ValueError as e:
        raise InvalidInitData("no user") from e
    if not isinstance(user, dict) or not isinstance(user.get("id"), int):
        raise InvalidInitData("no user")
    return user


class BotError(RuntimeError):
    def __init__(self, method: str, code: int, description: str):
        super().__init__(f"{method}: {code} {description}")
        self.code = code
        self.description = description


class BotApi:
    """Minimal Telegram Bot API client (JSON over HTTPS)."""

    def __init__(self, token: str, client=None):
        import httpx

        self.token = token
        self.base = f"https://api.telegram.org/bot{token}/"
        self.http = client or httpx.Client(timeout=70)

    def __call__(self, method: str, params: dict):
        import httpx

        try:
            data = self.http.post(self.base + method, json=params).json()
        except (httpx.HTTPError, ValueError) as e:  # network down, proxy refused, not JSON
            raise BotError(method, 0, f"Telegram unreachable: {e}") from e
        if not data.get("ok"):
            raise BotError(method, int(data.get("error_code") or 0), str(data.get("description") or ""))
        return data["result"]

    def download(self, file_id: str, max_bytes: int) -> bytes:
        info = self("getFile", {"file_id": file_id})
        if int(info.get("file_size") or 0) > max_bytes:
            raise ValueError("file too large")
        r = self.http.get(f"https://api.telegram.org/file/bot{self.token}/{info['file_path']}")
        r.raise_for_status()
        if len(r.content) > max_bytes:
            raise ValueError("file too large")
        return r.content


_api: BotApi | None = None


def bot_api() -> BotApi:
    """Shared client for the API process (invoice links); tests replace it."""
    global _api
    from app.core.config import get_settings

    token = get_settings().telegram_bot_token or ""
    if _api is None or _api.token != token:
        _api = BotApi(token)
    return _api


_username: dict[str, str] = {}


def bot_username(api) -> str | None:
    """The bot's @username (for invite links), asked once per token; None when Telegram is unreachable."""
    key = getattr(api, "token", "")
    if key not in _username:
        try:
            _username[key] = api("getMe", {})["username"]
        except (BotError, KeyError, TypeError):  # no link this time; the invite code still works
            logging.getLogger("telegram").warning("getMe failed; invite link without the bot name", exc_info=True)
            return None
    return _username[key]


def invoice_link(api, code: str, user_id: int, lang: str) -> str:
    """A Telegram Stars invoice link (opens the payment sheet in Telegram) for `premium` or a tip."""
    from app.services.premium import SUBSCRIPTION_SECONDS, products

    p = products()[code]
    title, description = INVOICE_TEXT[lang]["tip" if code.startswith("tip") else code]
    params = {
        "title": title,
        "description": description,
        "payload": f"{code}:{user_id}",
        "currency": "XTR",
        "prices": [{"label": title, "amount": p.stars}],
    }
    if p.subscription:
        params["subscription_period"] = SUBSCRIPTION_SECONDS
    return api("createInvoiceLink", params)


INVOICE_TEXT = {
    "pl": {
        "premium": (
            "Dobry Koszyk Premium (Rodzina)",
            "30 dni: wspólna lista zakupów i spiżarnia dla rodziny, raport wydatków, powiadomienia o promocjach.",
        ),
        "tip": ("Wsparcie Dobrego Koszyka", "Dobrowolne wsparcie projektu. Dziękujemy! Niczego nie odblokowuje."),
    },
    "ru": {
        "premium": (
            "Dobry Koszyk Premium (Семья)",
            "30 дней: общий список покупок и запасы для семьи, отчёт о тратах, уведомления об акциях.",
        ),
        "tip": ("Поддержать Dobry Koszyk", "Добровольная поддержка проекта. Спасибо! Ничего не открывает."),
    },
    "en": {
        "premium": (
            "Dobry Koszyk Premium (Family)",
            "30 days: shared shopping list and pantry for your family, spending report, deal alerts.",
        ),
        "tip": ("Support Dobry Koszyk", "Voluntary support for the project. Thank you! Unlocks nothing."),
    },
}
