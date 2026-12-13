"""Premium (Telegram Stars) and the receipt quota.

Products (prices in Stars from settings):
- `premium`: 30-day subscription — unlimited receipts, price alerts from the bot.
- `receipts`: one-off pack of receipt credits (used after the free monthly receipts)."""

from dataclasses import dataclass
from datetime import datetime, timedelta

from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models.telegram import TelegramAccount, TelegramPayment

SUBSCRIPTION_SECONDS = 30 * 24 * 3600


class QuotaExceeded(Exception):
    pass


@dataclass(frozen=True)
class StarProduct:
    code: str
    stars: int
    subscription: bool
    credits: int = 0


def products() -> dict[str, StarProduct]:
    s = get_settings()
    return {
        "premium": StarProduct("premium", s.telegram_premium_stars, subscription=True),
        "receipts": StarProduct(
            "receipts", s.telegram_pack_stars, subscription=False, credits=s.telegram_pack_receipts
        ),
    }


def is_premium(acc: TelegramAccount | None, now: datetime) -> bool:
    return bool(acc and acc.premium_until and acc.premium_until > now)


def receipts_left(acc: TelegramAccount, now: datetime) -> int | None:
    """None = unlimited (Premium)."""
    if is_premium(acc, now):
        return None
    used = acc.receipts_used if acc.receipts_month == now.strftime("%Y-%m") else 0
    return max(0, get_settings().telegram_free_receipts_per_month - used) + (acc.receipt_credits or 0)


def use_receipt(acc: TelegramAccount, now: datetime) -> None:
    """Counts one recognised receipt or raises QuotaExceeded (nothing is charged when OCR fails: call after it)."""
    if is_premium(acc, now):
        return
    month = now.strftime("%Y-%m")
    if acc.receipts_month != month:
        acc.receipts_month, acc.receipts_used = month, 0
    if acc.receipts_used < get_settings().telegram_free_receipts_per_month:
        acc.receipts_used += 1
    elif (acc.receipt_credits or 0) > 0:
        acc.receipt_credits -= 1
    else:
        raise QuotaExceeded


def check_receipt_quota(acc: TelegramAccount, now: datetime) -> None:
    if receipts_left(acc, now) == 0:
        raise QuotaExceeded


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
    elif product is not None:
        acc.receipt_credits = (acc.receipt_credits or 0) + product.credits
    db.flush()
    return True


def revoke_payment(db: Session, charge_id: str, now: datetime) -> TelegramPayment | None:
    """After a refund: takes back what the payment granted (as far as possible) and marks it refunded."""
    pay = db.query(TelegramPayment).filter_by(charge_id=charge_id).first()
    if pay is None or pay.refunded_at is not None:
        return None
    pay.refunded_at = now
    acc = db.get(TelegramAccount, pay.tg_user_id)
    product = products().get(pay.product)
    if acc is not None and product is not None:
        if product.subscription:
            acc.premium_until = now
        else:
            acc.receipt_credits = max(0, (acc.receipt_credits or 0) - product.credits)
    db.flush()
    return pay
