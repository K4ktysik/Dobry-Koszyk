"""Telegram Mini App: the user's own data, stored per Telegram account.

Auth: header `Authorization: tma <initData>` (signed by Telegram, checked with the bot token). The app keeps
working offline from its local copy and syncs the whole document here (the same format as the Google Drive copy).
Users can download, replace and delete THEIR OWN data only (RODO: right to erasure)."""

import json

from fastapi import APIRouter, Depends, Request, Response
from pydantic import BaseModel
from sqlalchemy.orm import Session
from starlette.concurrency import run_in_threadpool

from app.api.v1.observations import _limits, _read_limited
from app.bot import lang_of
from app.core import clock
from app.core.config import get_settings
from app.core.db import get_db
from app.core.errors import AppError
from app.models.telegram import TelegramAccount, TelegramReceipt
from app.services import ocr, premium
from app.services.telegram import BotError, InvalidInitData, bot_api, invoice_link, verify_init_data

router = APIRouter(prefix="/tg", tags=["telegram"])


def tg_user(request: Request) -> dict:
    s = get_settings()
    if not s.telegram_bot_token:
        raise AppError("Telegram is not configured on this server", code="telegram_disabled", status_code=503)
    scheme, _, data = (request.headers.get("authorization") or "").partition(" ")
    if scheme.lower() != "tma" or not data:
        raise AppError("Open the app from Telegram", code="unauthorized", status_code=401)
    try:
        return verify_init_data(data, s.telegram_bot_token, clock.now(), s.telegram_init_max_age_seconds)
    except InvalidInitData as e:
        raise AppError(
            "Telegram sign-in is invalid or expired; reopen the app", code="unauthorized", status_code=401
        ) from e


def _account(db: Session, user: dict) -> TelegramAccount:
    acc = db.get(TelegramAccount, user["id"])
    if acc is None:
        acc = TelegramAccount(tg_user_id=user["id"])
        db.add(acc)
    acc.first_name = (user.get("first_name") or "")[:128] or None
    acc.username = (user.get("username") or "")[:64] or None
    acc.language_code = (user.get("language_code") or "")[:16] or None
    acc.last_seen_at = clock.now()
    if acc.receipt_credits is None:
        acc.receipt_credits, acc.receipts_used = 0, 0
    return acc


def _me(acc: TelegramAccount) -> dict:
    now = clock.now()
    s = get_settings()
    p = premium.products()
    return {
        "id": acc.tg_user_id,
        "first_name": acc.first_name,
        "username": acc.username,
        "language_code": acc.language_code,
        "has_snapshot": acc.snapshot is not None,
        "snapshot_updated_at": acc.snapshot_updated_at.isoformat() if acc.snapshot_updated_at else None,
        "premium": premium.is_premium(acc, now),
        "premium_until": acc.premium_until.isoformat() if acc.premium_until else None,
        "receipts_left": premium.receipts_left(acc, now),  # null = unlimited
        "receipt_credits": acc.receipt_credits or 0,
        "free_receipts_per_month": s.telegram_free_receipts_per_month,
        "reminders": acc.reminders is not False,
        "price_alerts": acc.price_alerts is not False,
        "bot_can_message": acc.chat_id is not None and not acc.blocked,
        "offers": {code: {"stars": x.stars, "receipts": x.credits or None} for code, x in p.items()},
    }


@router.get("/me")
def me(user: dict = Depends(tg_user), db: Session = Depends(get_db)):
    acc = _account(db, user)
    db.commit()
    return _me(acc)


@router.get("/snapshot")
def get_snapshot(user: dict = Depends(tg_user), db: Session = Depends(get_db)):
    acc = db.get(TelegramAccount, user["id"])
    if acc is None or acc.snapshot is None:
        return Response(status_code=204)
    return acc.snapshot


@router.put("/snapshot")
async def put_snapshot(request: Request, user: dict = Depends(tg_user), db: Session = Depends(get_db)):
    s = get_settings()
    if _limits.add(f"tg-snap:{user['id']}", 3600) > s.telegram_snapshot_writes_per_hour:
        raise AppError("Too many saves, try again later", code="rate_limited", status_code=429)
    raw = await _read_limited(request, s.telegram_snapshot_max_bytes)
    try:
        data = json.loads(raw)
    except ValueError as e:
        raise AppError("Invalid JSON", code="validation_error", status_code=422) from e
    if not isinstance(data, dict) or not isinstance(data.get("keys"), dict):
        raise AppError("Not an app data document", code="validation_error", status_code=422)

    def save() -> dict:
        acc = _account(db, user)
        acc.snapshot = data
        acc.snapshot_bytes = len(raw)
        acc.snapshot_updated_at = clock.now()
        db.commit()
        return _me(acc)

    return await run_in_threadpool(save)


@router.delete("/me")
def delete_me(user: dict = Depends(tg_user), db: Session = Depends(get_db)):
    """Deletes everything the server keeps about this Telegram user."""
    acc = db.get(TelegramAccount, user["id"])
    if acc is not None:
        db.delete(acc)
        db.commit()
    return {"deleted": True}


class SettingsIn(BaseModel):
    reminders: bool | None = None
    price_alerts: bool | None = None


@router.patch("/settings")
def update_settings(body: SettingsIn, user: dict = Depends(tg_user), db: Session = Depends(get_db)):
    acc = _account(db, user)
    if body.reminders is not None:
        acc.reminders = body.reminders
    if body.price_alerts is not None:
        acc.price_alerts = body.price_alerts
    db.commit()
    return _me(acc)


@router.post("/receipts/ocr")
async def receipt_ocr(request: Request, user: dict = Depends(tg_user), db: Session = Depends(get_db)):
    """Receipt photo from the Mini App (no on-device OCR in a browser) -> text for the review screen. Counts
    against the free monthly receipts unless Premium. The image is not stored."""
    s = get_settings()
    if _limits.add(f"tg-ocr:{user['id']}", 60) > 6:
        raise AppError("Too many photos, try again in a minute", code="rate_limited", status_code=429)
    acc = _account(db, user)
    try:
        premium.check_receipt_quota(acc, clock.now())
    except premium.QuotaExceeded as e:
        db.commit()
        raise AppError("No receipt scans left this month", code="receipt_quota", status_code=402) from e
    raw = await _read_limited(request, s.telegram_receipt_max_bytes)
    try:
        text = await run_in_threadpool(ocr.recognize, raw)
    except ocr.OcrUnavailable as e:
        raise AppError("Receipt reading is unavailable on this server", code="ocr_unavailable", status_code=503) from e
    except ValueError as e:
        raise AppError("Not an image", code="validation_error", status_code=422) from e

    def save() -> dict:
        lines = [ln for ln in text.splitlines() if ln.strip()]
        rec_id = None
        if len(lines) >= 3:  # nothing readable: not counted
            premium.use_receipt(acc, clock.now())
            rec = TelegramReceipt(tg_user_id=acc.tg_user_id, text=text[:20000], via="app", created_at=clock.now())
            db.add(rec)
            db.flush()
            rec_id = rec.id
        db.commit()
        return {
            "id": rec_id,
            "text": text,
            "lines": len(lines),
            "receipts_left": premium.receipts_left(acc, clock.now()),
        }

    return await run_in_threadpool(save)


@router.get("/receipts/{receipt_id}")
def receipt_text(receipt_id: int, user: dict = Depends(tg_user), db: Session = Depends(get_db)):
    rec = db.get(TelegramReceipt, receipt_id)
    if rec is None or rec.tg_user_id != user["id"]:
        raise AppError("Receipt not found", code="not_found", status_code=404)
    return {"id": rec.id, "text": rec.text, "created_at": rec.created_at.isoformat()}


class InvoiceIn(BaseModel):
    product: str


@router.post("/invoice")
def create_invoice(body: InvoiceIn, user: dict = Depends(tg_user), db: Session = Depends(get_db)):
    """A Telegram Stars invoice link; the Mini App opens it with Telegram.WebApp.openInvoice."""
    if body.product not in premium.products():
        raise AppError("Unknown product", code="validation_error", status_code=422)
    acc = _account(db, user)
    db.commit()
    try:
        link = invoice_link(bot_api(), body.product, acc.tg_user_id, lang_of(acc.language_code))
    except BotError as e:
        raise AppError(
            "Telegram payments are unavailable, try again later", code="payments_unavailable", status_code=503
        ) from e
    return {"link": link}
