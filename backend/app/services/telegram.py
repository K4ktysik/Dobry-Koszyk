"""Telegram Mini App sign-in: checks the `initData` string Telegram gives the web app.

https://core.telegram.org/bots/webapps#validating-data-received-via-the-mini-app — the data is signed with
HMAC-SHA256 using the key HMAC-SHA256("WebAppData", bot_token). Only the server knows the bot token, so a valid
signature proves Telegram issued the data for this user."""

import hashlib
import hmac
import json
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
