"""python -m app.bot — runs the Telegram bot (long polling). Needs DK_TELEGRAM_BOT_TOKEN."""

import logging
import time

import httpx

from app.bot import COMMANDS, menu_button, run_once
from app.core.config import get_settings
from app.core.db import SessionLocal

log = logging.getLogger("bot")


class BotApi:
    def __init__(self, token: str):
        self.base = f"https://api.telegram.org/bot{token}/"
        self.http = httpx.Client(timeout=70)

    def __call__(self, method: str, params: dict):
        r = self.http.post(self.base + method, json=params)
        data = r.json()
        if not data.get("ok"):
            log.warning("%s failed: %s", method, data.get("description"))
            return None
        return data["result"]


def current_webapp_url() -> str | None:
    """The fixed address (own domain / VPS), or the quick tunnel's current one (changes on every restart)."""
    s = get_settings()
    if s.telegram_webapp_url:
        return s.telegram_webapp_url
    if s.telegram_tunnel_metrics_url:
        try:
            host = httpx.get(s.telegram_tunnel_metrics_url.rstrip("/") + "/quicktunnel", timeout=5).json()["hostname"]
            return f"https://{host}/app/" if host else None
        except (httpx.HTTPError, ValueError, KeyError):
            return None
    return None


def main() -> None:
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s %(message)s")
    s = get_settings()
    if not s.telegram_bot_token:
        raise SystemExit("DK_TELEGRAM_BOT_TOKEN is not set (docs/TELEGRAM.md)")
    api = BotApi(s.telegram_bot_token)
    api("deleteWebhook", {})
    for lang, cmds in COMMANDS.items():
        api("setMyCommands", {"commands": cmds, "language_code": lang})
    api("setMyCommands", {"commands": COMMANDS["en"]})
    url, checked, offset = None, 0.0, 0
    while True:
        if time.monotonic() - checked > 60:  # the tunnel address may change after a restart
            checked = time.monotonic()
            new = current_webapp_url()
            if new and new != url:
                url = new
                api("setChatMenuButton", {"menu_button": menu_button(url)})
                log.info("Mini App address: %s", url)
        try:
            offset = run_once(api, SessionLocal, offset, url, url.removesuffix("/app/") if url else None)
        except httpx.HTTPError as e:
            log.warning("Telegram unreachable: %s", e)
            time.sleep(5)


if __name__ == "__main__":
    main()
