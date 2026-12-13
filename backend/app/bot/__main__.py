"""python -m app.bot — runs the Telegram bot (long polling). Needs DK_TELEGRAM_BOT_TOKEN."""

import logging
import time

import httpx

from app.bot import COMMANDS, Ctx, menu_button, run_once, send_daily
from app.core import clock
from app.core.config import get_settings
from app.core.db import SessionLocal
from app.services.telegram import BotApi, BotError

log = logging.getLogger("bot")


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
        commands = [{"command": c, "description": d} for c, d in cmds]
        api("setMyCommands", {"commands": commands, "language_code": lang})
        if lang == "en":
            api("setMyCommands", {"commands": commands})

    def safe_api(method: str, params: dict):
        try:
            return api(method, params)
        except BotError as e:
            log.warning("%s failed: %s", method, e)
            return None

    ctx = Ctx(
        webapp_url=None,
        base_url=None,
        now=clock.now,
        api=api,
        download=lambda file_id: api.download(file_id, s.telegram_receipt_max_bytes),
    )
    checked, last_daily, offset = 0.0, 0.0, 0
    while True:
        if time.monotonic() - checked > 60:  # the tunnel address may change after a restart
            checked = time.monotonic()
            new = current_webapp_url()
            if new and new != ctx.webapp_url:
                ctx.webapp_url, ctx.base_url = new, new.removesuffix("/").removesuffix("/app")
                safe_api("setChatMenuButton", {"menu_button": menu_button(new)})
                log.info("Mini App address: %s", new)
        if time.monotonic() - last_daily > 600:  # reminders/alerts: checked every 10 min, sent once a day
            last_daily = time.monotonic()
            try:
                with SessionLocal() as db:
                    n = send_daily(db, api, clock.now())
                if n:
                    log.info("daily messages sent: %s", n)
            except Exception:  # noqa: BLE001
                log.exception("daily messages failed")
        try:
            offset = run_once(safe_api, SessionLocal, offset, ctx)
        except httpx.HTTPError as e:
            log.warning("Telegram unreachable: %s", e)
            time.sleep(5)


if __name__ == "__main__":
    main()
