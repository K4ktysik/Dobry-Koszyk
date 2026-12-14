"""Telegram bot: opens the Mini App, reads receipt photos, sells Premium for Telegram Stars, sends expiry
reminders and deal alerts, privacy/terms/refund commands, owner statistics.

Long polling (getUpdates), so it works the same on a home PC behind a tunnel and on a VPS: the bot only makes
outgoing requests. `handle_update` returns the Bot API calls to make (tests check them without Telegram)."""

import logging
from collections.abc import Callable
from dataclasses import dataclass, field
from datetime import datetime

from sqlalchemy import func
from sqlalchemy.orm import Session

from app.bot.texts import COMMANDS, T
from app.core.config import get_settings
from app.models.telegram import TelegramAccount, TelegramFamily, TelegramPayment, TelegramReceipt
from app.services import family, ocr, premium, reminders
from app.services.telegram import BotError, invoice_link

log = logging.getLogger("bot")
Call = tuple[str, dict]

__all__ = ["COMMANDS", "Ctx", "daily_messages", "handle_update", "lang_of", "menu_button", "run_once"]


@dataclass
class Ctx:
    """What handlers need from the outside world (replaced by fakes in tests)."""

    webapp_url: str | None
    base_url: str | None
    now: Callable[[], datetime]
    api: Callable[[str, dict], object] = lambda m, p: None  # noqa: E731 - immediate calls (typing, invoice links)
    download: Callable[[str], bytes] = lambda file_id: b""  # noqa: E731
    recognize: Callable[[bytes], str] = field(default=ocr.recognize)


def lang_of(code: str | None) -> str:
    c = (code or "").lower()[:2]
    if c in ("ru", "uk", "be", "kk"):
        return "ru"
    if c == "pl":
        return "pl"
    return "en"


def menu_button(url: str) -> dict:
    return {"type": "web_app", "text": "Dobry Koszyk", "web_app": {"url": url}}


def _send(chat: int, text: str, **extra) -> Call:
    return ("sendMessage", {"chat_id": chat, "text": text, **extra})


def _open_button(t: dict, url: str, label: str | None = None) -> dict:
    return {"inline_keyboard": [[{"text": label or t["open"], "web_app": {"url": url}}]]}


def _account(db: Session, user: dict, chat_id: int | None = None) -> TelegramAccount:
    acc = db.get(TelegramAccount, user["id"])
    if acc is None:
        acc = TelegramAccount(tg_user_id=user["id"], receipts_used=0)
        db.add(acc)
    if chat_id is not None:
        acc.chat_id = chat_id
        acc.blocked = False
    acc.first_name = (user.get("first_name") or "")[:128] or None
    acc.username = (user.get("username") or "")[:64] or None
    acc.language_code = (user.get("language_code") or "")[:16] or None
    return acc


def _fmt_date(d: datetime) -> str:
    return d.strftime("%d.%m.%Y")


def _with_query(url: str, query: str) -> str:
    return url + ("&" if "?" in url else "?") + query


def handle_update(update: dict, db: Session, ctx: Ctx) -> list[Call]:
    if q := update.get("pre_checkout_query"):
        ok = (
            premium.payload_valid(q.get("invoice_payload", ""), int(q.get("total_amount") or 0))
            and q.get("currency") == "XTR"
        )
        params = {"pre_checkout_query_id": q["id"], "ok": ok}
        if not ok:
            params["error_message"] = "This offer has changed, please open /premium again."
        return [("answerPreCheckoutQuery", params)]
    if cb := update.get("callback_query"):
        return _callback(cb, db)
    msg = update.get("message")
    if (
        not msg
        or msg.get("chat", {}).get("type") != "private"
        or not isinstance((msg.get("from") or {}).get("id"), int)
    ):
        return []
    user = msg["from"]
    chat = msg["chat"]["id"]
    lang = lang_of(user.get("language_code"))
    t = T[lang]
    if pay := msg.get("successful_payment"):
        return _paid(db, user, chat, pay, ctx, t)
    if msg.get("photo") or (msg.get("document") or {}).get("mime_type", "").startswith("image/"):
        return _receipt_photo(db, user, chat, msg, ctx, t)
    text = msg.get("text") or ""
    cmd, _, arg = text.partition(" ")
    cmd = cmd.split("@")[0].lower() if text.startswith("/") else ""
    s = get_settings()
    if cmd == "/start":
        acc = _account(db, user, chat)
        payload = arg.strip()
        joined: str | None = None
        if payload.startswith("fam_"):  # family invite: t.me/<bot>?start=fam_<code>
            try:
                family.join(db, acc, payload[4:], ctx.now())
                joined = "family_joined"
            except family.FamilyError as e:
                joined = f"family_{e.code}"
            payload = "family"
        if payload and not acc.source:  # first touch wins: t.me/<bot>?start=<source>
            acc.source = "".join(ch for ch in payload if ch.isalnum() or ch in "_-")[:64] or None
        db.commit()
        if not ctx.webapp_url:
            return [_send(chat, t["no_url"])]
        name = user.get("first_name") or ""
        text = t[joined] if joined else t["start"].format(name=name).replace(", !", "!")
        return [_send(chat, text, reply_markup=_open_button(t, ctx.webapp_url))]
    if cmd == "/privacy":
        return [_send(chat, t["privacy"].format(url=f"{ctx.base_url or ''}/privacy"))]
    if cmd == "/terms":
        return [_send(chat, t["terms"].format(url=f"{ctx.base_url or ''}/terms"))]
    if cmd == "/paysupport":
        return [_send(chat, t["paysupport"].format(contact=s.privacy_controller, url=f"{ctx.base_url or ''}/terms"))]
    if cmd == "/delete":
        kb = [
            [
                {"text": t["delete_yes"], "callback_data": "delete:yes"},
                {"text": t["delete_no"], "callback_data": "delete:no"},
            ]
        ]
        return [_send(chat, t["delete_ask"], reply_markup={"inline_keyboard": kb})]
    if cmd == "/reminders":
        acc = _account(db, user, chat)
        acc.reminders = not acc.reminders
        db.commit()
        return [_send(chat, t["reminders_on" if acc.reminders else "reminders_off"])]
    if cmd == "/premium":
        return _premium(db, user, chat, ctx, lang)
    if cmd in ("/donate", "/support"):
        return _tips(user, chat, ctx, lang)
    if cmd == "/stats" and s.telegram_admin_id and user["id"] == s.telegram_admin_id:
        return [_send(chat, stats_text(db, ctx.now()))]
    if cmd == "/refund" and s.telegram_admin_id and user["id"] == s.telegram_admin_id:
        return _refund(db, chat, arg, ctx)
    return [_send(chat, t["help"])]


def _invoice_button(ctx: Ctx, code: str, user_id: int, lang: str, text: str) -> dict:
    return {"text": text, "url": invoice_link(ctx.api, code, user_id, lang)}


def _tip_row(ctx: Ctx, user_id: int, lang: str) -> list[dict]:
    return [
        _invoice_button(ctx, code, user_id, lang, f"{p.stars} ⭐")
        for code, p in premium.products().items()
        if code.startswith("tip")
    ]


def _premium(db: Session, user: dict, chat: int, ctx: Ctx, lang: str) -> list[Call]:
    t = T[lang]
    s = get_settings()
    acc = _account(db, user, chat)
    db.commit()
    now = ctx.now()
    if premium.is_premium(acc, now):
        status = t["premium_active"].format(date=_fmt_date(acc.premium_until))
    elif premium.has_premium(db, acc, now):
        status = t["premium_family"]
    else:
        status = t["premium_none"]
    p = premium.products()
    text = t["premium_info"].format(stars=p["premium"].stars, members=s.telegram_family_max_members, status=status)
    buttons = []
    try:
        buttons = [
            [
                _invoice_button(
                    ctx, "premium", user["id"], lang, t["buy_premium"].format(stars=f"{p['premium'].stars} ⭐")
                )
            ],
            _tip_row(ctx, user["id"], lang),
        ]
    except (BotError, TypeError, KeyError):
        log.exception("invoice link failed")
    extra = {"reply_markup": {"inline_keyboard": buttons}} if buttons else {}
    return [_send(chat, text, **extra)]


def _tips(user: dict, chat: int, ctx: Ctx, lang: str) -> list[Call]:
    t = T[lang]
    try:
        row = _tip_row(ctx, user["id"], lang)
    except (BotError, TypeError, KeyError):
        log.exception("invoice link failed")
        row = []
    extra = {"reply_markup": {"inline_keyboard": [row]}} if row else {}
    return [_send(chat, t["tips"], **extra)]


def _paid(db: Session, user: dict, chat: int, pay: dict, ctx: Ctx, t: dict) -> list[Call]:
    now = ctx.now()
    exp = pay.get("subscription_expiration_date")
    premium.apply_payment(
        db,
        user["id"],
        pay.get("invoice_payload", ""),
        int(pay.get("total_amount") or 0),
        pay.get("telegram_payment_charge_id") or "",
        now,
        subscription_expires=datetime.fromtimestamp(exp, tz=now.tzinfo) if exp else None,
        recurring=bool(pay.get("is_recurring")),
    )
    acc = _account(db, user, chat)
    db.commit()
    if pay.get("invoice_payload", "").startswith("premium") and acc.premium_until:
        return [_send(chat, t["paid_premium"].format(date=_fmt_date(acc.premium_until)))]
    return [_send(chat, t["paid_tip"])]


def _receipt_photo(db: Session, user: dict, chat: int, msg: dict, ctx: Ctx, t: dict) -> list[Call]:
    s = get_settings()
    acc = _account(db, user, chat)
    now = ctx.now()
    try:
        premium.check_receipt_limit(acc, now)
    except premium.ReceiptLimit:
        db.commit()
        return [_send(chat, t["receipt_limit"].format(n=s.telegram_receipts_per_day))]
    file_id = msg["photo"][-1]["file_id"] if msg.get("photo") else msg["document"]["file_id"]  # largest size
    ctx.api("sendMessage", {"chat_id": chat, "text": t["ocr_busy"]})
    try:
        text = ctx.recognize(ctx.download(file_id))
    except ocr.OcrUnavailable:
        log.exception("OCR unavailable")
        return [_send(chat, t["ocr_off"])]
    except ValueError:
        return [_send(chat, t["ocr_bad"])]
    lines = [ln for ln in text.splitlines() if ln.strip()]
    if len(lines) < 3:
        return [_send(chat, t["ocr_empty"])]
    premium.use_receipt(acc, now)
    rec = TelegramReceipt(tg_user_id=acc.tg_user_id, text=text[:20000], via="bot", created_at=now)
    db.add(rec)
    db.commit()
    reply = t["ocr_done"].format(lines=len(lines))
    if not ctx.webapp_url:
        return [_send(chat, reply + "\n\n" + t["no_url"])]
    url = _with_query(ctx.webapp_url, f"receipt={rec.id}")
    return [_send(chat, reply, reply_markup=_open_button(t, url, t["ocr_review"]))]


def _refund(db: Session, chat: int, arg: str, ctx: Ctx) -> list[Call]:
    charge = arg.strip()
    pay = db.query(TelegramPayment).filter_by(charge_id=charge).first()
    if pay is None:
        return [_send(chat, "Payment not found. Usage: /refund <telegram_payment_charge_id>")]
    try:
        ctx.api("refundStarPayment", {"user_id": pay.tg_user_id, "telegram_payment_charge_id": charge})
    except BotError as e:
        return [_send(chat, f"Telegram refused the refund: {e.description}")]
    premium.revoke_payment(db, charge, ctx.now())
    db.commit()
    return [_send(chat, f"Refunded {pay.stars} Stars to {pay.tg_user_id} ({pay.product}).")]


def _callback(cb: dict, db: Session) -> list[Call]:
    user = cb.get("from") or {}
    t = T[lang_of(user.get("language_code"))]
    msg = cb.get("message") or {}
    calls: list[Call] = [("answerCallbackQuery", {"callback_query_id": cb["id"]})]
    if cb.get("data") == "delete:yes" and isinstance(user.get("id"), int):
        if acc := db.get(TelegramAccount, user["id"]):
            family.leave(db, acc)
            db.delete(acc)
            db.commit()
        text = t["deleted"]
    else:
        text = t["kept"]
    if msg:
        calls.append(("editMessageText", {"chat_id": msg["chat"]["id"], "message_id": msg["message_id"], "text": text}))
    return calls


def stats_text(db: Session, now: datetime) -> str:
    """Owner's view: users and money per ad source (t.me/<bot>?start=<source>)."""
    users = dict(
        db.query(func.coalesce(TelegramAccount.source, "-"), func.count()).group_by(TelegramAccount.source).all()
    )
    paid = (
        db.query(func.coalesce(TelegramPayment.source, "-"), func.count(), func.sum(TelegramPayment.stars))
        .filter(TelegramPayment.refunded_at.is_(None))
        .group_by(TelegramPayment.source)
    )
    money = {src: (n, stars or 0) for src, n, stars in paid}
    active = db.query(func.count()).select_from(TelegramAccount).filter(TelegramAccount.premium_until > now).scalar()
    lines = ["Source: users / payments / Stars"]
    for src in sorted(set(users) | set(money)):
        n, stars = money.get(src, (0, 0))
        lines.append(f"{src}: {users.get(src, 0)} / {n} / {stars}")
    families = db.query(func.count()).select_from(TelegramFamily).scalar()
    in_families = db.query(func.count()).select_from(TelegramAccount).filter(TelegramAccount.family_id.is_not(None))
    lines.append(f"Premium now: {active}. Total users: {sum(users.values())}.")
    lines.append(f"Families: {families}, people in families: {in_families.scalar()}.")
    last = db.query(TelegramPayment).order_by(TelegramPayment.created_at.desc()).limit(5).all()
    if last:
        lines.append("Last payments (for /refund):")
        for pay in last:
            mark = " refunded" if pay.refunded_at else ""
            lines.append(f"{pay.created_at:%Y-%m-%d} {pay.product} {pay.stars}⭐ {pay.charge_id}{mark}")
    return "\n".join(lines)


def _day_text(t: dict, left: int) -> str:
    if left == 0:
        return t["expired_in"]
    return t["days_in"].format(n=left) if left > 0 else t["days_ago"].format(n=-left)


def _money(grosze: int) -> str:
    return f"{grosze // 100},{grosze % 100:02d}"


def daily_messages(db: Session, now: datetime) -> list[tuple[int, Call]]:
    """Expiry reminders (all users who allow them) and deal alerts (Premium), at most once a day each, from the
    configured hour (DK_TIMEZONE). Returns (user id, call); the account is marked as notified."""
    s = get_settings()
    if now.hour < s.telegram_reminder_hour:
        return []
    today = now.date()
    out: list[tuple[int, Call]] = []
    accounts = db.query(TelegramAccount).filter(
        TelegramAccount.chat_id.is_not(None), TelegramAccount.blocked.is_(False), TelegramAccount.snapshot.is_not(None)
    )
    for acc in accounts:
        t = T[lang_of(acc.language_code)]
        snap = family.overlay(db, acc, acc.snapshot, now)  # family members see the shared pantry/list
        if acc.reminders and acc.last_reminder_on != today:
            acc.last_reminder_on = today
            items = reminders.expiring_items(snap, today, s.telegram_reminder_days)
            if items:
                body = "\n".join(f"• {e.name} — {_day_text(t, e.days_left)}" for e in items[:15])
                out.append((acc.tg_user_id, _send(acc.chat_id, t["expiring"].format(items=body))))
        if acc.price_alerts and premium.has_premium(db, acc, now) and acc.last_alert_on != today:
            acc.last_alert_on = today
            already = {int(k) for k in (acc.alerted or {})}
            alerts = reminders.promotions_for(
                db, reminders.shopping_ingredients(snap), today, s.telegram_alerts_include_demo, already
            )
            if alerts:
                lines = []
                for a in alerts[:10]:
                    key = "promo_line" if a.price_grosze is not None else "promo_line_np"
                    lines.append(
                        t[key].format(
                            item=a.item,
                            product=a.product,
                            store=a.store,
                            price=_money(a.price_grosze or 0),
                            regular=_money(a.regular_grosze),
                            to=a.valid_to.strftime("%d.%m"),
                        )
                        + (t["demo"] if a.demo else "")
                    )
                kept = {k: v for k, v in (acc.alerted or {}).items() if v >= today.isoformat()}
                acc.alerted = {**kept, **{str(a.promotion_id): a.valid_to.isoformat() for a in alerts[:10]}}
                out.append((acc.tg_user_id, _send(acc.chat_id, t["promos"].format(items="\n".join(lines)))))
    db.commit()
    return out


def send_daily(db: Session, api: Callable[[str, dict], object], now: datetime) -> int:
    """Sends the daily messages; users who blocked the bot are marked and skipped from then on."""
    sent = 0
    for user_id, (method, params) in daily_messages(db, now):
        try:
            api(method, params)
            sent += 1
        except BotError as e:
            if e.code == 403 and (acc := db.get(TelegramAccount, user_id)):
                acc.blocked = True
        except Exception:  # noqa: BLE001
            log.exception("daily message to %s failed", user_id)
    db.commit()
    return sent


def run_once(
    api: Callable[[str, dict], object], db_factory: Callable[[], Session], offset: int, ctx: Ctx, timeout: int = 50
) -> int:
    """One getUpdates round; returns the next offset. Errors in one update never stop the bot."""
    updates = api(
        "getUpdates",
        {
            "offset": offset,
            "timeout": timeout,
            "allowed_updates": ["message", "callback_query", "pre_checkout_query"],
        },
    )
    for u in updates or []:  # type: ignore[union-attr]
        offset = max(offset, u["update_id"] + 1)
        try:
            with db_factory() as db:
                for method, params in handle_update(u, db, ctx):
                    api(method, params)
        except Exception:  # noqa: BLE001
            log.exception("update %s failed", u.get("update_id"))
    return offset
