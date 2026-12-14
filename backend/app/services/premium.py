"""Premium "Family" and tips (Telegram Stars), and the daily receipt limit.

Receipts are free for everyone. Products (prices in Stars from settings):
- `premium`: 30-day subscription for the owner and their family (shared shopping list and pantry, spending
  report, deal alerts from the bot). Family members get Premium while the owner has it.
- `tip1`..`tip3`: voluntary support; unlock nothing."""

from dataclasses import dataclass
from datetime import datetime, timedelta

from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models.telegram import TelegramAccount, TelegramFamily, TelegramPayment

SUBSCRIPTION_SECONDS = 30 * 24 * 3600


class ReceiptLimit(Exception):
    """Too many receipts today (anti-abuse; receipts themselves are free)."""


@dataclass(frozen=True)
class StarProduct:
    code: str
    stars: int
    subscription: bool


def products() -> dict[str, StarProduct]:
    s = get_settings()
    out = {"premium": StarProduct("premium", s.telegram_premium_stars, subscription=True)}
    for i, stars in enumerate(s.telegram_tip_stars[:3], start=1):
        out[f"tip{i}"] = StarProduct(f"tip{i}", stars, subscription=False)
    return out


def is_premium(acc: TelegramAccount | None, now: datetime) -> bool:
    """The account itself paid (owner of a family)."""
    return bool(acc and acc.premium_until and acc.premium_until > now)


def has_premium(db: Session, acc: TelegramAccount | None, now: datetime) -> bool:
    """Premium features: own subscription, or a member of a family whose owner has Premium."""
    if acc is None:
        return False
    if is_premium(acc, now):
        return True
    if acc.family_id is None:
        return False
    fam = db.get(TelegramFamily, acc.family_id)
    return fam is not None and is_premium(db.get(TelegramAccount, fam.owner_id), now)


def receipts_left_today(acc: TelegramAccount, now: datetime) -> int:
    used = (acc.receipts_used or 0) if acc.receipts_day == now.date() else 0
    return max(0, get_settings().telegram_receipts_per_day - used)


def check_receipt_limit(acc: TelegramAccount, now: datetime) -> None:
    if receipts_left_today(acc, now) == 0:
        raise ReceiptLimit


def use_receipt(acc: TelegramAccount, now: datetime) -> None:
    """Counts one recognised receipt (call after OCR succeeded) or raises ReceiptLimit."""
    check_receipt_limit(acc, now)
    if acc.receipts_day != now.date():
        acc.receipts_day, acc.receipts_used = now.date(), 0
    acc.receipts_used = (acc.receipts_used or 0) + 1


def payload_valid(payload: str, stars: int) -> bool:
    """pre_checkout_query check: payload is `<product>:<user id>` and the price is the current one."""
    code, _, uid = payload.partition(":")
    p = products().get(code)
    return p is not None and uid.isdigit() and p.stars == stars


def apply_payment(
    db: Session,
    user_id: int,
    payload: str,
    stars: int,
    charge_id: str,
    now: datetime,
    *,
    subscription_expires: datetime | None = None,
    recurring: bool = False,
) -> bool:
    """Records a successful payment and grants what was bought. Idempotent by charge id; returns False when the
    payment was already recorded."""
    if db.query(TelegramPayment).filter_by(charge_id=charge_id).first():
        return False
    code = payload.partition(":")[0]
    product = products().get(code)
    acc = db.get(TelegramAccount, user_id)
    if acc is None:
        acc = TelegramAccount(tg_user_id=user_id)
        db.add(acc)
    db.add(
        TelegramPayment(
            tg_user_id=user_id,
            product=code,
            stars=stars,
            charge_id=charge_id,
            recurring=recurring,
            source=acc.source,
            created_at=now,
        )
    )
    if product is not None and product.subscription:
        start = acc.premium_until if acc.premium_until and acc.premium_until > now else now
        acc.premium_until = subscription_expires or start + timedelta(seconds=SUBSCRIPTION_SECONDS)
    db.flush()
    return True


def revoke_payment(db: Session, charge_id: str, now: datetime) -> TelegramPayment | None:
    """After a refund: takes back what the payment granted and marks it refunded."""
    pay = db.query(TelegramPayment).filter_by(charge_id=charge_id).first()
    if pay is None or pay.refunded_at is not None:
        return None
    pay.refunded_at = now
    acc = db.get(TelegramAccount, pay.tg_user_id)
    product = products().get(pay.product)
    if acc is not None and product is not None and product.subscription:
        acc.premium_until = now
    db.flush()
    return pay
