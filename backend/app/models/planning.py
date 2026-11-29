from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import JSON, Boolean, Date, DateTime, ForeignKey, Integer, Numeric, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.db import Base
from app.models.base import TimestampMixin


class MealPlan(TimestampMixin, Base):
    __tablename__ = "meal_plans"
    id: Mapped[int] = mapped_column(primary_key=True)
    household_id: Mapped[int] = mapped_column(ForeignKey("households.id", ondelete="CASCADE"), index=True)
    week_start: Mapped[date] = mapped_column(Date, index=True)
    status: Mapped[str] = mapped_column(String(16), default="active")  # active | archived
    budget_grosze: Mapped[int | None] = mapped_column(Integer)
    optimization_mode: Mapped[str] = mapped_column(String(32))
    params: Mapped[dict] = mapped_column(JSON, default=dict)
    summary: Mapped[dict] = mapped_column(JSON, default=dict)
    solver_status: Mapped[str] = mapped_column(String(24))
    version: Mapped[int] = mapped_column(Integer, default=1)

    items: Mapped[list["MealPlanItem"]] = relationship(
        back_populates="plan", cascade="all, delete-orphan", order_by="(MealPlanItem.day, MealPlanItem.slot_order)"
    )


class MealPlanItem(TimestampMixin, Base):
    __tablename__ = "meal_plan_items"
    __table_args__ = (UniqueConstraint("plan_id", "day", "meal_type"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    plan_id: Mapped[int] = mapped_column(ForeignKey("meal_plans.id", ondelete="CASCADE"), index=True)
    day: Mapped[date] = mapped_column(Date)
    meal_type: Mapped[str] = mapped_column(String(24))
    slot_order: Mapped[int] = mapped_column(Integer, default=0)
    recipe_id: Mapped[int] = mapped_column(ForeignKey("recipes.id"))
    # Total portions cooked, in percent of a standard serving (sum of eaters' portion_pct).
    portions_pct: Mapped[int] = mapped_column(Integer)
    is_locked: Mapped[bool] = mapped_column(Boolean, default=False)
    prep_day: Mapped[date | None] = mapped_column(Date)  # day it is cooked (batch cooking), defaults to `day`
    cost_grosze: Mapped[int | None] = mapped_column(Integer)  # cost of ingredients used for this meal
    notes: Mapped[dict] = mapped_column(JSON, default=dict)  # alternatives used, warnings, dropped optionals
    cooked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    plan: Mapped[MealPlan] = relationship(back_populates="items")


class ShoppingList(TimestampMixin, Base):
    __tablename__ = "shopping_lists"
    id: Mapped[int] = mapped_column(primary_key=True)
    household_id: Mapped[int] = mapped_column(ForeignKey("households.id", ondelete="CASCADE"), index=True)
    meal_plan_id: Mapped[int | None] = mapped_column(ForeignKey("meal_plans.id", ondelete="SET NULL"), index=True)
    name: Mapped[str] = mapped_column(String(120))
    version: Mapped[int] = mapped_column(Integer, default=1)

    items: Mapped[list["ShoppingListItem"]] = relationship(
        back_populates="shopping_list", cascade="all, delete-orphan", order_by="ShoppingListItem.id"
    )


class ShoppingListItem(TimestampMixin, Base):
    __tablename__ = "shopping_list_items"
    __table_args__ = (UniqueConstraint("shopping_list_id", "client_uuid"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    shopping_list_id: Mapped[int] = mapped_column(ForeignKey("shopping_lists.id", ondelete="CASCADE"), index=True)
    client_uuid: Mapped[str | None] = mapped_column(String(64))
    ingredient_id: Mapped[int | None] = mapped_column(ForeignKey("ingredients.id"))
    offer_id: Mapped[int | None] = mapped_column(ForeignKey("product_offers.id", ondelete="SET NULL"))
    promotion_id: Mapped[int | None] = mapped_column(ForeignKey("promotions.id", ondelete="SET NULL"))
    store_id: Mapped[int | None] = mapped_column(ForeignKey("stores.id"))
    name: Mapped[str] = mapped_column(String(255))
    category: Mapped[str | None] = mapped_column(String(32))
    quantity_needed: Mapped[Decimal | None] = mapped_column(Numeric(12, 3))
    unit: Mapped[str | None] = mapped_column(String(4))
    package_count: Mapped[int] = mapped_column(Integer, default=1)
    package_quantity: Mapped[Decimal | None] = mapped_column(Numeric(12, 3))
    regular_total_grosze: Mapped[int | None] = mapped_column(Integer)
    final_total_grosze: Mapped[int | None] = mapped_column(Integer)
    savings_grosze: Mapped[int] = mapped_column(Integer, default=0)
    promo_note: Mapped[str | None] = mapped_column(String(255))
    note: Mapped[str | None] = mapped_column(String(255))
    promo_valid_to: Mapped[date | None] = mapped_column(Date)
    price_confidence: Mapped[str | None] = mapped_column(String(16))
    is_manual: Mapped[bool] = mapped_column(Boolean, default=False)
    is_checked: Mapped[bool] = mapped_column(Boolean, default=False)
    checked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    added_to_pantry: Mapped[bool] = mapped_column(Boolean, default=False)

    shopping_list: Mapped[ShoppingList] = relationship(back_populates="items")


class PantryItem(TimestampMixin, Base):
    __tablename__ = "pantry_items"
    id: Mapped[int] = mapped_column(primary_key=True)
    household_id: Mapped[int] = mapped_column(ForeignKey("households.id", ondelete="CASCADE"), index=True)
    ingredient_id: Mapped[int | None] = mapped_column(ForeignKey("ingredients.id"), index=True)
    name: Mapped[str] = mapped_column(String(255))
    category: Mapped[str | None] = mapped_column(String(32))
    unit: Mapped[str] = mapped_column(String(4))
    # Cached sum of transactions. NULL quantity + quantity_known=False means "some, amount unknown".
    quantity: Mapped[Decimal | None] = mapped_column(Numeric(12, 3))
    quantity_known: Mapped[bool] = mapped_column(Boolean, default=True)
    storage: Mapped[str] = mapped_column(String(16), default="cupboard")  # fridge | freezer | cupboard
    expires_on: Mapped[date | None] = mapped_column(Date)
    purchased_on: Mapped[date | None] = mapped_column(Date)


class PantryTransaction(Base):
    __tablename__ = "pantry_transactions"
    id: Mapped[int] = mapped_column(primary_key=True)
    pantry_item_id: Mapped[int] = mapped_column(ForeignKey("pantry_items.id", ondelete="CASCADE"), index=True)
    user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"))
    kind: Mapped[str] = mapped_column(String(16))  # add | consume | adjust | discard | undo
    delta: Mapped[Decimal | None] = mapped_column(Numeric(12, 3))
    reason: Mapped[str | None] = mapped_column(String(64))
    ref_type: Mapped[str | None] = mapped_column(String(32))
    ref_id: Mapped[int | None] = mapped_column(Integer)
    reverted_by_id: Mapped[int | None] = mapped_column(ForeignKey("pantry_transactions.id"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
