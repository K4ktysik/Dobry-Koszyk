from datetime import date, datetime

from sqlalchemy import JSON, BigInteger, Boolean, Date, DateTime, ForeignKey, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.core.db import Base
from app.models.base import TimestampMixin


class TelegramAccount(TimestampMixin, Base):
    """A Telegram user of the Mini App. `snapshot` is the app's own sync document (the same JSON the Android app
    keeps on Google Drive). The bot reads its pantry/shopping parts for reminders. Deleting the row deletes
    everything about the user except payment records (kept for accounting and refunds)."""

    __tablename__ = "tg_accounts"
    tg_user_id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=False)
    first_name: Mapped[str | None] = mapped_column(String(128))
    username: Mapped[str | None] = mapped_column(String(64))
    language_code: Mapped[str | None] = mapped_column(String(16))
    # The bot may message this user (they pressed /start and did not block the bot).
    chat_id: Mapped[int | None] = mapped_column(BigInteger)
    snapshot: Mapped[dict | None] = mapped_column(JSON)
    snapshot_bytes: Mapped[int] = mapped_column(Integer, default=0)
    snapshot_updated_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    last_seen_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    # Where the user came from: the /start payload (t.me/<bot>?start=<source>), for measuring ads.
    source: Mapped[str | None] = mapped_column(String(64))
    # Premium (Telegram Stars) and the family it covers.
    premium_until: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    family_id: Mapped[int | None] = mapped_column(
        ForeignKey("tg_families.id", ondelete="SET NULL", name="tg_accounts_family_id_fkey"), index=True
    )
    # Anti-abuse limit for free receipt recognition.
    receipts_day: Mapped[date | None] = mapped_column(Date)
    receipts_used: Mapped[int] = mapped_column(Integer, default=0)  # on `receipts_day`
    # Bot messages.
    reminders: Mapped[bool] = mapped_column(Boolean, default=True)
    price_alerts: Mapped[bool] = mapped_column(Boolean, default=True)
    last_reminder_on: Mapped[date | None] = mapped_column(Date)
    last_alert_on: Mapped[date | None] = mapped_column(Date)
    alerted: Mapped[dict | None] = mapped_column(JSON)  # promotion ids already announced {id: valid_to}
    blocked: Mapped[bool] = mapped_column(Boolean, default=False)  # user blocked the bot (403)


class TelegramFamily(Base):
    """A family sharing the shopping list and the pantry. Works while the owner has Premium; members join with the
    invite code (t.me/<bot>?start=fam_<code>). `snapshot` holds only the shared documents, in the sync format
    {key: {mtime, data}}; every member's own snapshot also keeps a copy, so leaving loses nothing."""

    __tablename__ = "tg_families"
    id: Mapped[int] = mapped_column(primary_key=True)
    owner_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("tg_accounts.tg_user_id", ondelete="CASCADE", use_alter=True, name="tg_families_owner_id_fkey"),
        unique=True,
    )
    invite_code: Mapped[str] = mapped_column(String(16), unique=True)
    snapshot: Mapped[dict | None] = mapped_column(JSON)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    updated_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class TelegramReceipt(Base):
    """Text recognised from a receipt photo, waiting to be reviewed in the Mini App."""

    __tablename__ = "tg_receipts"
    id: Mapped[int] = mapped_column(primary_key=True)
    tg_user_id: Mapped[int] = mapped_column(
        BigInteger, ForeignKey("tg_accounts.tg_user_id", ondelete="CASCADE"), index=True
    )
    text: Mapped[str] = mapped_column(Text)
    via: Mapped[str] = mapped_column(String(8))  # bot | app
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))


class TelegramPayment(Base):
    """A Telegram Stars payment. Not linked by a foreign key: kept after the user deletes their data."""

    __tablename__ = "tg_payments"
    id: Mapped[int] = mapped_column(primary_key=True)
    tg_user_id: Mapped[int] = mapped_column(BigInteger, index=True)
    product: Mapped[str] = mapped_column(String(32))
    stars: Mapped[int] = mapped_column(Integer)
    charge_id: Mapped[str] = mapped_column(String(128), unique=True)
    recurring: Mapped[bool] = mapped_column(Boolean, default=False)
    source: Mapped[str | None] = mapped_column(String(64))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    refunded_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
