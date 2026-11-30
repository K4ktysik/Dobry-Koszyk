"""Provider interface for store price/promotion data sources.

Every data source (a store integration, a licensed feed, a manual CSV import, the demo dataset)
implements StoreDataProvider and returns *normalized* records. Persistence, deduplication, matching
and price history live in app.services.imports — providers never touch the database.
"""

from __future__ import annotations

import abc
from dataclasses import dataclass, field
from datetime import date, datetime
from decimal import Decimal


class ProviderUnavailable(Exception):
    """Raised when a provider cannot legally/technically deliver data right now."""


@dataclass
class NormalizedPromotion:
    kind: str
    params: dict
    valid_from: date
    valid_to: date
    loyalty_program_code: str | None = None
    requires_coupon_activation: bool = False
    min_qty: int | None = None
    max_qty: int | None = None
    days_of_week: list[int] | None = None
    region: str | None = None
    min_basket_grosze: int | None = None
    description: str | None = None
    source_url: str | None = None


@dataclass
class NormalizedOffer:
    store_code: str
    product_name: str
    package_quantity: Decimal
    package_unit: str  # g | ml | pcs
    regular_price_grosze: int
    brand: str | None = None
    ean: str | None = None
    category: str | None = None
    ingredient_code: str | None = None  # explicit mapping if the source provides/curates it
    external_id: str | None = None
    region: str | None = None
    valid_from: date | None = None
    valid_to: date | None = None
    source_url: str | None = None
    observed_at: datetime | None = None  # when the price was actually seen (crowd/receipt data); default: now
    promotions: list[NormalizedPromotion] = field(default_factory=list)


@dataclass
class ProviderStatus:
    code: str
    name: str
    available: bool
    kind: str  # demo | manual | provider | open_data
    is_demo: bool
    supports: list[str]
    reason: str | None = None
    research_ref: str | None = None


class StoreDataProvider(abc.ABC):
    code: str
    name: str
    kind: str = "provider"
    is_demo: bool = False
    confidence: str = "live"  # confidence assigned to offers produced by this provider
    license_note: str | None = None

    @abc.abstractmethod
    def status(self) -> ProviderStatus: ...

    @abc.abstractmethod
    def fetch_offers(self, today: date) -> list[NormalizedOffer]:
        """Return current offers (regular prices + promotions). May raise ProviderUnavailable."""

    def last_updated(self) -> datetime | None:  # pragma: no cover - optional
        return None
