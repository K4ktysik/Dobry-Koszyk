"""Telegram Mini App: the user's own data, stored per Telegram account.

Auth: header `Authorization: tma <initData>` (signed by Telegram, checked with the bot token). The app keeps
working offline from its local copy and syncs the whole document here (the same format as the Google Drive copy).
Users can download, replace and delete THEIR OWN data only (RODO: right to erasure)."""

import json

from fastapi import APIRouter, Depends, Request, Response
from sqlalchemy.orm import Session
from starlette.concurrency import run_in_threadpool

from app.api.v1.observations import _limits, _read_limited
from app.core import clock
from app.core.config import get_settings
from app.core.db import get_db
from app.core.errors import AppError
from app.models.telegram import TelegramAccount
from app.services.telegram import InvalidInitData, verify_init_data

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
    return acc


def _me(acc: TelegramAccount) -> dict:
    return {
        "id": acc.tg_user_id,
        "first_name": acc.first_name,
        "username": acc.username,
        "language_code": acc.language_code,
        "has_snapshot": acc.snapshot is not None,
        "snapshot_updated_at": acc.snapshot_updated_at.isoformat() if acc.snapshot_updated_at else None,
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
