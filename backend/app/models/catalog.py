from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import (
    JSON,
    Boolean,
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    Numeric,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.db import Base
from app.models.base import TimestampMixin


class Store(TimestampMixin, Base):
    __tablename__ = "stores"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(32), unique=True)
    name: Mapped[str] = mapped_column(String(80))
    website: Mapped[str | None] = mapped_column(String(255))
    brand_color: Mapped[str | None] = mapped_column(String(9))
    # none: no price data | demo: illustrative data only | manual: admin/CSV imported | live: automated source
    integration_status: Mapped[str] = mapped_column(String(16), default="none")
    priority: Mapped[int] = mapped_column(Integer, default=100)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)


class StoreLocation(TimestampMixin, Base):
    __tablename__ = "store_locations"
    id: Mapped[int] = mapped_column(primary_key=True)
    store_id: Mapped[int] = mapped_column(ForeignKey("stores.id", ondelete="CASCADE"), index=True)
    city: Mapped[str] = mapped_column(String(120))
    postal_code: Mapped[str | None] = mapped_column(String(10))
    address: Mapped[str | None] = mapped_column(String(255))
    region: Mapped[str | None] = mapped_column(String(64))


class LoyaltyProgram(TimestampMixin, Base):
    __tablename__ = "loyalty_programs"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(32), unique=True)
    store_id: Mapped[int] = mapped_column(ForeignKey("stores.id", ondelete="CASCADE"))
    name: Mapped[str] = mapped_column(String(80))
    has_coupons: Mapped[bool] = mapped_column(Boolean, default=True)


class KitchenEquipment(Base):
    __tablename__ = "kitchen_equipment"
    code: Mapped[str] = mapped_column(String(32), primary_key=True)
    # appliance: something a user owns | capability: abstract need ("hob") satisfied by appliances
    kind: Mapped[str] = mapped_column(String(16), default="appliance")
    names: Mapped[dict] = mapped_column(JSON)
    provides: Mapped[list] = mapped_column(JSON, default=list)  # capability codes this appliance satisfies
    icon: Mapped[str | None] = mapped_column(String(32))


class Allergen(Base):
    __tablename__ = "allergens"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(32), unique=True)
    names: Mapped[dict] = mapped_column(JSON)
    is_eu14: Mapped[bool] = mapped_column(Boolean, default=True)


class Ingredient(TimestampMixin, Base):
    __tablename__ = "ingredients"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(64), unique=True)
    category: Mapped[str] = mapped_column(String(32), index=True)
    base_unit: Mapped[str] = mapped_column(String(4))  # g | ml | pcs
    # Grams per 1 base unit (ml density or average piece weight). Needed for nutrition of ml/pcs.
    grams_per_unit: Mapped[Decimal | None] = mapped_column(Numeric(10, 3))
    kcal_100g: Mapped[Decimal | None] = mapped_column(Numeric(8, 2))
    protein_100g: Mapped[Decimal | None] = mapped_column(Numeric(8, 2))
    fat_100g: Mapped[Decimal | None] = mapped_column(Numeric(8, 2))
    carbs_100g: Mapped[Decimal | None] = mapped_column(Numeric(8, 2))
    fiber_100g: Mapped[Decimal | None] = mapped_column(Numeric(8, 2))
    nutrition_source: Mapped[str | None] = mapped_column(String(255))
    nutrition_verified: Mapped[bool] = mapped_column(Boolean, default=False)
    # Diet-relevant composition flags (strict diet filtering).
    contains_meat: Mapped[bool] = mapped_column(Boolean, default=False)
    contains_fish: Mapped[bool] = mapped_column(Boolean, default=False)
    contains_seafood: Mapped[bool] = mapped_column(Boolean, default=False)
    contains_dairy: Mapped[bool] = mapped_column(Boolean, default=False)
    contains_lactose: Mapped[bool] = mapped_column(Boolean, default=False)
    contains_egg: Mapped[bool] = mapped_column(Boolean, default=False)
    contains_honey: Mapped[bool] = mapped_column(Boolean, default=False)
    is_spicy: Mapped[bool] = mapped_column(Boolean, default=False)
    # If False, we do NOT know the allergen profile → treated as unsafe for any user with allergies.
    allergen_info_complete: Mapped[bool] = mapped_column(Boolean, default=False)
    default_storage: Mapped[str] = mapped_column(String(16), default="cupboard")  # fridge | freezer | cupboard
    shelf_life_days: Mapped[int | None] = mapped_column(Integer)

    aliases: Mapped[list["IngredientAlias"]] = relationship(back_populates="ingredient", cascade="all, delete-orphan")
    allergen_links: Mapped[list["IngredientAllergen"]] = relationship(cascade="all, delete-orphan")


class IngredientAlias(Base):
    __tablename__ = "ingredient_aliases"
    __table_args__ = (UniqueConstraint("ingredient_id", "lang", "name"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    ingredient_id: Mapped[int] = mapped_column(ForeignKey("ingredients.id", ondelete="CASCADE"), index=True)
    lang: Mapped[str] = mapped_column(String(8))
    name: Mapped[str] = mapped_column(String(120))
    normalized: Mapped[str] = mapped_column(String(120), index=True)
    is_primary: Mapped[bool] = mapped_column(Boolean, default=False)

    ingredient: Mapped[Ingredient] = relationship(back_populates="aliases")


class IngredientAllergen(Base):
    __tablename__ = "ingredient_allergens"
    __table_args__ = (UniqueConstraint("ingredient_id", "allergen_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    ingredient_id: Mapped[int] = mapped_column(ForeignKey("ingredients.id", ondelete="CASCADE"), index=True)
    allergen_id: Mapped[int] = mapped_column(ForeignKey("allergens.id", ondelete="CASCADE"))
    level: Mapped[str] = mapped_column(String(16), default="contains")  # contains | may_contain


class IngredientSubstitution(Base):
    __tablename__ = "ingredient_substitutions"
    __table_args__ = (UniqueConstraint("ingredient_id", "substitute_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    ingredient_id: Mapped[int] = mapped_column(ForeignKey("ingredients.id", ondelete="CASCADE"), index=True)
    substitute_id: Mapped[int] = mapped_column(ForeignKey("ingredients.id", ondelete="CASCADE"))
    ratio_pct: Mapped[int] = mapped_column(Integer, default=100)
    note: Mapped[dict | None] = mapped_column(JSON)


class DataSource(TimestampMixin, Base):
    __tablename__ = "data_sources"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(48), unique=True)
    name: Mapped[str] = mapped_column(String(120))
    kind: Mapped[str] = mapped_column(String(16))  # demo | manual | provider | receipt | open_data
    is_demo: Mapped[bool] = mapped_column(Boolean, default=False)
    status: Mapped[str] = mapped_column(String(16), default="unknown")  # ok | error | disabled | unknown
    license_note: Mapped[str | None] = mapped_column(Text)
    last_success_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    last_error: Mapped[str | None] = mapped_column(Text)


class ImportJob(TimestampMixin, Base):
    __tablename__ = "import_jobs"
    id: Mapped[int] = mapped_column(primary_key=True)
    data_source_id: Mapped[int] = mapped_column(ForeignKey("data_sources.id", ondelete="CASCADE"), index=True)
    status: Mapped[str] = mapped_column(String(16), default="running")  # running | ok | partial | failed
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    finished_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    stats: Mapped[dict] = mapped_column(JSON, default=dict)
    errors: Mapped[list] = mapped_column(JSON, default=list)


class Product(TimestampMixin, Base):
    """A concrete retail product (brand + package), optionally matched to a base ingredient."""

    __tablename__ = "products"
    id: Mapped[int] = mapped_column(primary_key=True)
    ingredient_id: Mapped[int | None] = mapped_column(ForeignKey("ingredients.id", ondelete="SET NULL"), index=True)
    name: Mapped[str] = mapped_column(String(255))
    normalized_name: Mapped[str] = mapped_column(String(255), index=True)
    brand: Mapped[str | None] = mapped_column(String(120))
    category: Mapped[str | None] = mapped_column(String(64))
    # Package size expressed in the matched ingredient's base unit (g, ml, pcs).
    package_quantity: Mapped[Decimal] = mapped_column(Numeric(12, 3))
    package_unit: Mapped[str] = mapped_column(String(4))
    units_per_package: Mapped[int] = mapped_column(Integer, default=1)
    match_status: Mapped[str] = mapped_column(String(16), default="unmatched")  # auto|confirmed|rejected|unmatched
    match_confidence: Mapped[int | None] = mapped_column(Integer)  # 0..100
    # Allergen info from the product label where known. Keys: allergen codes; values: contains|may_contain
    allergens: Mapped[dict | None] = mapped_column(JSON)
    image_url: Mapped[str | None] = mapped_column(String(512))
    # Open Food Facts enrichment (crowd-sourced, ODbL): per-100 g nutrition, ingredient list, last sync.
    nutrition: Mapped[dict | None] = mapped_column(JSON)
    ingredients_text: Mapped[str | None] = mapped_column(Text)
    off_synced_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    barcodes: Mapped[list["ProductBarcode"]] = relationship(cascade="all, delete-orphan")


class ProductBarcode(Base):
    __tablename__ = "product_barcodes"
    id: Mapped[int] = mapped_column(primary_key=True)
    product_id: Mapped[int] = mapped_column(ForeignKey("products.id", ondelete="CASCADE"), index=True)
    code: Mapped[str] = mapped_column(String(32), unique=True)
    format: Mapped[str] = mapped_column(String(16), default="EAN13")


class ProductOffer(TimestampMixin, Base):
    """A store's offer for a product: regular price, validity, provenance and confidence."""

    __tablename__ = "product_offers"
    __table_args__ = (
        CheckConstraint("regular_price_grosze > 0", name="ck_offer_price_positive"),
        Index("ix_offer_store_product", "store_id", "product_id"),
    )
    id: Mapped[int] = mapped_column(primary_key=True)
    product_id: Mapped[int] = mapped_column(ForeignKey("products.id", ondelete="CASCADE"), index=True)
    store_id: Mapped[int] = mapped_column(ForeignKey("stores.id", ondelete="CASCADE"), index=True)
    data_source_id: Mapped[int] = mapped_column(ForeignKey("data_sources.id"))
    external_id: Mapped[str | None] = mapped_column(String(128))
    regular_price_grosze: Mapped[int] = mapped_column(Integer)
    region: Mapped[str | None] = mapped_column(String(64))  # None = nationwide
    valid_from: Mapped[date | None] = mapped_column(Date)
    valid_to: Mapped[date | None] = mapped_column(Date)
    source_url: Mapped[str | None] = mapped_column(String(512))
    fetched_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    # live | manual | user_observed | estimated | demo
    confidence: Mapped[str] = mapped_column(String(16))
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)

    product: Mapped[Product] = relationship()
    promotions: Mapped[list["Promotion"]] = relationship(back_populates="offer", cascade="all, delete-orphan")


class Promotion(TimestampMixin, Base):
    __tablename__ = "promotions"
    id: Mapped[int] = mapped_column(primary_key=True)
    offer_id: Mapped[int] = mapped_column(ForeignKey("product_offers.id", ondelete="CASCADE"), index=True)
    # percent | fixed_price | buy_x_get_y | nth_item_discount | multi_buy
    kind: Mapped[str] = mapped_column(String(24))
    params: Mapped[dict] = mapped_column(JSON, default=dict)
    valid_from: Mapped[date] = mapped_column(Date)
    valid_to: Mapped[date] = mapped_column(Date)
    requires_loyalty_program_id: Mapped[int | None] = mapped_column(ForeignKey("loyalty_programs.id"))
    requires_coupon_activation: Mapped[bool] = mapped_column(Boolean, default=False)
    min_qty: Mapped[int | None] = mapped_column(Integer)
    max_qty: Mapped[int | None] = mapped_column(Integer)  # max discounted units per customer/transaction
    days_of_week: Mapped[list | None] = mapped_column(JSON)  # 0=Mon..6=Sun, None = every day
    region: Mapped[str | None] = mapped_column(String(64))
    min_basket_grosze: Mapped[int | None] = mapped_column(Integer)
    description: Mapped[str | None] = mapped_column(String(255))
    source_url: Mapped[str | None] = mapped_column(String(512))
    confidence: Mapped[str] = mapped_column(String(16), default="demo")

    offer: Mapped[ProductOffer] = relationship(back_populates="promotions")


class PriceHistory(Base):
    __tablename__ = "price_history"
    __table_args__ = (Index("ix_price_history_product_store", "product_id", "store_id", "observed_at"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    product_id: Mapped[int] = mapped_column(ForeignKey("products.id", ondelete="CASCADE"))
    store_id: Mapped[int] = mapped_column(ForeignKey("stores.id", ondelete="CASCADE"))
    price_grosze: Mapped[int] = mapped_column(Integer)
    promo_price_grosze: Mapped[int | None] = mapped_column(Integer)
    observed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    source: Mapped[str] = mapped_column(String(16))  # offer | receipt | manual
    data_source_id: Mapped[int | None] = mapped_column(ForeignKey("data_sources.id"))


class PriceObservation(Base):
    """A price a user actually paid, shared with explicit consent (anonymous: only a salted device hash).

    Accepted observations from enough independent devices are aggregated into 'user_observed' offers
    (app.services.crowd) that every user receives with the next price update."""

    __tablename__ = "price_observations"
    __table_args__ = (
        CheckConstraint("price_grosze > 0", name="ck_observation_price_positive"),
        CheckConstraint("package_milli > 0", name="ck_observation_package_positive"),
        Index("ix_observation_store_ingredient", "store_id", "ingredient_id", "observed_at"),
    )
    id: Mapped[int] = mapped_column(primary_key=True)
    device_hash: Mapped[str] = mapped_column(String(64), index=True)
    # Recipe ingredient (aggregated into offers) — or a generic product code / a product the user named.
    ingredient_id: Mapped[int | None] = mapped_column(ForeignKey("ingredients.id", ondelete="CASCADE"), index=True)
    generic_code: Mapped[str | None] = mapped_column(String(64), index=True)
    product_name: Mapped[str | None] = mapped_column(String(160))
    store_id: Mapped[int | None] = mapped_column(ForeignKey("stores.id", ondelete="CASCADE"))
    store_name: Mapped[str | None] = mapped_column(String(120))  # store typed by the user (not a known chain)
    store_osm_id: Mapped[str | None] = mapped_column(String(32))
    package_milli: Mapped[int] = mapped_column(Integer)  # package size in the ingredient's base unit ×1000
    price_grosze: Mapped[int] = mapped_column(Integer)  # paid per package
    regular_price_grosze: Mapped[int | None] = mapped_column(Integer)  # undiscounted price, if the user knows it
    discounted: Mapped[bool] = mapped_column(Boolean, default=False)
    loyalty_card: Mapped[bool] = mapped_column(Boolean, default=False)
    source: Mapped[str] = mapped_column(String(16))  # receipt | pantry | list | manual
    observed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    received_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    status: Mapped[str] = mapped_column(String(16), default="accepted", index=True)  # accepted | review | rejected
    status_reason: Mapped[str | None] = mapped_column(String(64))
