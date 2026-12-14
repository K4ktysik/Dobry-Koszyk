"""Premium families: members share the shopping list and the pantry through the server.

Each member's own snapshot keeps a full copy (so leaving or an expired Premium loses nothing). While the family is
active (the owner has Premium), reading a snapshot overlays the family's shared documents, and saving one updates
them when the member's copy is newer ("newer wins" per document, the same rule as the app's sync)."""

import secrets
from datetime import UTC, datetime

from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models.telegram import TelegramAccount, TelegramFamily
from app.services import premium

SHARED_KEYS = ("shopping", "pantry")


class FamilyError(Exception):
    def __init__(self, code: str):
        super().__init__(code)
        self.code = code  # premium_required | not_found | inactive | full | owner_elsewhere | not_owner


def _mtime(entry: dict | None) -> datetime:
    try:
        t = datetime.fromisoformat(str((entry or {}).get("mtime")).replace("Z", "+00:00"))
    except ValueError:
        return datetime(1970, 1, 1, tzinfo=UTC)
    return t if t.tzinfo else t.replace(tzinfo=UTC)


def _iso(now: datetime) -> str:
    return now.astimezone(UTC).isoformat()


def family_of(db: Session, acc: TelegramAccount | None) -> TelegramFamily | None:
    return db.get(TelegramFamily, acc.family_id) if acc is not None and acc.family_id else None


def is_active(db: Session, fam: TelegramFamily | None, now: datetime) -> bool:
    return fam is not None and premium.is_premium(db.get(TelegramAccount, fam.owner_id), now)


def members(db: Session, fam: TelegramFamily) -> list[TelegramAccount]:
    rows = db.query(TelegramAccount).filter(TelegramAccount.family_id == fam.id).all()
    return sorted(rows, key=lambda a: (a.tg_user_id != fam.owner_id, a.first_name or ""))


def create(db: Session, acc: TelegramAccount, now: datetime) -> TelegramFamily:
    """The Premium owner's family (created once; the owner's current list and pantry become the shared ones)."""
    if not premium.is_premium(acc, now):
        raise FamilyError("premium_required")
    own = db.query(TelegramFamily).filter_by(owner_id=acc.tg_user_id).first()
    if own is not None:
        acc.family_id = own.id
        return own
    shared = {k: v for k, v in ((acc.snapshot or {}).get("keys") or {}).items() if k in SHARED_KEYS}
    fam = TelegramFamily(
        owner_id=acc.tg_user_id,
        invite_code=secrets.token_urlsafe(9)[:12],
        snapshot=shared,
        created_at=now,
        updated_at=now,
    )
    db.add(fam)
    db.flush()
    acc.family_id = fam.id
    db.flush()
    return fam


def join(db: Session, acc: TelegramAccount, code: str, now: datetime) -> TelegramFamily:
    fam = db.query(TelegramFamily).filter_by(invite_code=code.strip()).first() if code.strip() else None
    if fam is None:
        raise FamilyError("not_found")
    if acc.family_id == fam.id:
        return fam
    if not is_active(db, fam, now):
        raise FamilyError("inactive")
    if db.query(TelegramFamily).filter_by(owner_id=acc.tg_user_id).first() is not None:
        raise FamilyError("owner_elsewhere")
    if len(members(db, fam)) >= get_settings().telegram_family_max_members:
        raise FamilyError("full")
    acc.family_id = fam.id
    # The family's list and pantry replace the newcomer's: mark them newer than anything on their phone.
    fam.snapshot = {k: {**v, "mtime": _iso(now)} for k, v in (fam.snapshot or {}).items()}
    fam.updated_at = now
    db.flush()
    return fam


def leave(db: Session, acc: TelegramAccount) -> None:
    """A member leaves; the owner leaving ends the family for everyone (members keep their copies)."""
    fam = family_of(db, acc)
    if fam is None:
        return
    if fam.owner_id == acc.tg_user_id:
        for m in members(db, fam):
            m.family_id = None
        db.flush()
        db.delete(fam)
    else:
        acc.family_id = None
    db.flush()


def remove(db: Session, owner: TelegramAccount, member_id: int) -> None:
    fam = family_of(db, owner)
    if fam is None or fam.owner_id != owner.tg_user_id:
        raise FamilyError("not_owner")
    m = db.get(TelegramAccount, member_id)
    if m is not None and m.family_id == fam.id and m.tg_user_id != owner.tg_user_id:
        m.family_id = None
        db.flush()


def overlay(db: Session, acc: TelegramAccount, snapshot: dict | None, now: datetime) -> dict | None:
    """The snapshot to send to a member: their own, with the active family's shared documents."""
    fam = family_of(db, acc)
    if not is_active(db, fam, now) or not fam.snapshot:
        return snapshot
    out = dict(snapshot or {"format": 1, "keys": {}})
    keys = dict(out.get("keys") or {})
    for k, entry in fam.snapshot.items():
        if k in SHARED_KEYS and _mtime(entry) >= _mtime(keys.get(k)):
            keys[k] = entry
    out["keys"] = keys
    return out


def absorb(db: Session, acc: TelegramAccount, snapshot: dict, now: datetime) -> None:
    """After a member saved their snapshot: newer shared documents become the family's."""
    fam = family_of(db, acc)
    if not is_active(db, fam, now):
        return
    shared = dict(fam.snapshot or {})
    changed = False
    for k in SHARED_KEYS:
        entry = (snapshot.get("keys") or {}).get(k)
        if isinstance(entry, dict) and _mtime(entry) > _mtime(shared.get(k)):
            shared[k] = entry
            changed = True
    if changed:
        fam.snapshot = shared
        fam.updated_at = now


def info(db: Session, acc: TelegramAccount, now: datetime, bot_username: str | None) -> dict | None:
    fam = family_of(db, acc)
    if fam is None:
        return None
    owner = fam.owner_id == acc.tg_user_id
    return {
        "active": is_active(db, fam, now),
        "owner": owner,
        "owner_name": (db.get(TelegramAccount, fam.owner_id) or TelegramAccount()).first_name,
        "members": [
            {"id": m.tg_user_id, "name": m.first_name or m.username or "?", "owner": m.tg_user_id == fam.owner_id}
            for m in members(db, fam)
        ],
        "max_members": get_settings().telegram_family_max_members,
        "invite_code": fam.invite_code if owner else None,
        "invite_link": f"https://t.me/{bot_username}?start=fam_{fam.invite_code}" if owner and bot_username else None,
    }
