from datetime import datetime

from sqlalchemy import JSON, BigInteger, DateTime, Integer, String
from sqlalchemy.orm import Mapped, mapped_column

from app.core.db import Base
from app.models.base import TimestampMixin


class TelegramAccount(TimestampMixin, Base):
    """A Telegram user of the Mini App. `snapshot` is the app's own sync document (the same JSON the Android app
    keeps on Google Drive); the server stores it and never interprets it. Deleting the row deletes everything."""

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
