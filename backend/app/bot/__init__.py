"""Telegram bot: opens the Mini App, privacy policy, deleting the user's data.

Long polling (getUpdates), so it works the same on a home PC behind a tunnel and on a VPS: the bot only makes
outgoing requests. `handle_update` is pure apart from the database and returns the Bot API calls to make."""

import logging
from collections.abc import Callable

from sqlalchemy.orm import Session

from app.models.telegram import TelegramAccount

log = logging.getLogger("bot")
Call = tuple[str, dict]

_T = {
    "pl": {
        "start": "Cześć, {name}! Dobry Koszyk planuje posiłki z tego, co tanie w Twoich sklepach, pilnuje "
        "spiżarni i listy zakupów. Otwórz aplikację przyciskiem poniżej.",
        "open": "Otwórz Dobry Koszyk",
        "privacy": "Polityka prywatności: {url}",
        "delete_ask": "Usunąć wszystkie Twoje dane z serwera (spiżarnia, listy, ceny, ustawienia)? Tego nie da się "
        "cofnąć.",
        "delete_yes": "Tak, usuń",
        "delete_no": "Anuluj",
        "deleted": "Gotowe: Twoje dane zostały usunięte z serwera.",
        "kept": "Nic nie usunięto.",
        "help": "/start — otwórz aplikację\n/privacy — polityka prywatności\n/delete — usuń moje dane",
        "no_url": "Aplikacja jest chwilowo niedostępna (serwer się uruchamia). Spróbuj za minutę.",
    },
    "ru": {
        "start": "Привет, {name}! Dobry Koszyk составляет меню из того, что дёшево в ваших магазинах, следит за "
        "запасами и списком покупок. Откройте приложение кнопкой ниже.",
        "open": "Открыть Dobry Koszyk",
        "privacy": "Политика конфиденциальности: {url}",
        "delete_ask": "Удалить все ваши данные с сервера (запасы, списки, цены, настройки)? Это нельзя отменить.",
        "delete_yes": "Да, удалить",
        "delete_no": "Отмена",
        "deleted": "Готово: ваши данные удалены с сервера.",
        "kept": "Ничего не удалено.",
        "help": "/start — открыть приложение\n/privacy — политика конфиденциальности\n/delete — удалить мои данные",
        "no_url": "Приложение временно недоступно (сервер запускается). Попробуйте через минуту.",
    },
    "en": {
        "start": "Hi, {name}! Dobry Koszyk plans meals from what is cheap in your shops and keeps track of your "
        "pantry and shopping list. Open the app with the button below.",
        "open": "Open Dobry Koszyk",
        "privacy": "Privacy policy: {url}",
        "delete_ask": "Delete all your data from the server (pantry, lists, prices, settings)? This cannot be undone.",
        "delete_yes": "Yes, delete",
        "delete_no": "Cancel",
        "deleted": "Done: your data was deleted from the server.",
        "kept": "Nothing was deleted.",
        "help": "/start — open the app\n/privacy — privacy policy\n/delete — delete my data",
        "no_url": "The app is temporarily unavailable (the server is starting). Try again in a minute.",
    },
}

COMMANDS = {
    lang: [
        {"command": "start", "description": t["open"]},
        {"command": "privacy", "description": t["privacy"].split(":")[0]},
        {"command": "delete", "description": t["delete_yes"].split(",")[-1].strip().capitalize()},
    ]
    for lang, t in _T.items()
}


def lang_of(code: str | None) -> str:
    c = (code or "").lower()[:2]
    if c in ("ru", "uk", "be", "kk"):
        return "ru"
    if c == "pl":
        return "pl"
    return "en"


def menu_button(url: str) -> dict:
    return {"type": "web_app", "text": "Dobry Koszyk", "web_app": {"url": url}}


def handle_update(update: dict, db: Session, webapp_url: str | None, base_url: str | None) -> list[Call]:
    if cb := update.get("callback_query"):
        return _callback(cb, db)
    msg = update.get("message")
    if not msg or "text" not in msg or msg.get("chat", {}).get("type") != "private":
        return []
    user = msg.get("from") or {}
    chat = msg["chat"]["id"]
    t = _T[lang_of(user.get("language_code"))]
    cmd = msg["text"].split()[0].split("@")[0].lower() if msg["text"].startswith("/") else ""
    if cmd == "/start":
        _remember(db, user, chat)
        if not webapp_url:
            return [("sendMessage", {"chat_id": chat, "text": t["no_url"]})]
        name = user.get("first_name") or ""
        return [
            (
                "sendMessage",
                {
                    "chat_id": chat,
                    "text": t["start"].format(name=name).replace(", !", "!"),
                    "reply_markup": {"inline_keyboard": [[{"text": t["open"], "web_app": {"url": webapp_url}}]]},
                },
            )
        ]
    if cmd == "/privacy":
        return [("sendMessage", {"chat_id": chat, "text": t["privacy"].format(url=f"{base_url or ''}/privacy")})]
    if cmd == "/delete":
        kb = [
            [
                {"text": t["delete_yes"], "callback_data": "delete:yes"},
                {"text": t["delete_no"], "callback_data": "delete:no"},
            ]
        ]
        return [("sendMessage", {"chat_id": chat, "text": t["delete_ask"], "reply_markup": {"inline_keyboard": kb}})]
    return [("sendMessage", {"chat_id": chat, "text": t["help"]})]


def _remember(db: Session, user: dict, chat_id: int) -> None:
    if not isinstance(user.get("id"), int):
        return
    acc = db.get(TelegramAccount, user["id"]) or TelegramAccount(tg_user_id=user["id"])
    acc.chat_id = chat_id
    acc.first_name = (user.get("first_name") or "")[:128] or None
    acc.username = (user.get("username") or "")[:64] or None
    acc.language_code = (user.get("language_code") or "")[:16] or None
    db.add(acc)
    db.commit()


def _callback(cb: dict, db: Session) -> list[Call]:
    user = cb.get("from") or {}
    t = _T[lang_of(user.get("language_code"))]
    msg = cb.get("message") or {}
    calls: list[Call] = [("answerCallbackQuery", {"callback_query_id": cb["id"]})]
    if cb.get("data") == "delete:yes" and isinstance(user.get("id"), int):
        if acc := db.get(TelegramAccount, user["id"]):
            db.delete(acc)
            db.commit()
        text = t["deleted"]
    else:
        text = t["kept"]
    if msg:
        calls.append(("editMessageText", {"chat_id": msg["chat"]["id"], "message_id": msg["message_id"], "text": text}))
    return calls


def run_once(
    api: Callable[[str, dict], object],
    db_factory: Callable[[], Session],
    offset: int,
    webapp_url: str | None,
    base_url: str | None,
    timeout: int = 50,
) -> int:
    """One getUpdates round; returns the next offset. Errors in one update never stop the bot."""
    updates = api(
        "getUpdates", {"offset": offset, "timeout": timeout, "allowed_updates": ["message", "callback_query"]}
    )
    for u in updates or []:  # type: ignore[union-attr]
        offset = max(offset, u["update_id"] + 1)
        try:
            with db_factory() as db:
                for method, params in handle_update(u, db, webapp_url, base_url):
                    api(method, params)
        except Exception:  # noqa: BLE001
            log.exception("update %s failed", u.get("update_id"))
    return offset
