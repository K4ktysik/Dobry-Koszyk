"""Single source of 'now' so tests can freeze time deterministically."""

from datetime import date, datetime
from zoneinfo import ZoneInfo

from app.core.config import get_settings

_frozen: datetime | None = None


def freeze(dt: datetime | None) -> None:
    global _frozen
    _frozen = dt


def now() -> datetime:
    if _frozen is not None:
        return _frozen
    return datetime.now(ZoneInfo(get_settings().timezone))


def today() -> date:
    return now().date()
