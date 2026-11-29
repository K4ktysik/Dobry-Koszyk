from datetime import datetime

from sqlalchemy import JSON, Boolean, DateTime, ForeignKey, Integer, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.db import Base
from app.models.base import TimestampMixin


class User(TimestampMixin, Base):
    __tablename__ = "users"
    id: Mapped[int] = mapped_column(primary_key=True)
    email: Mapped[str | None] = mapped_column(String(320), unique=True, index=True)
    password_hash: Mapped[str | None] = mapped_column(String(255))
    is_guest: Mapped[bool] = mapped_column(Boolean, default=True)
    is_admin: Mapped[bool] = mapped_column(Boolean, default=False)
    display_name: Mapped[str | None] = mapped_column(String(80))
    language: Mapped[str] = mapped_column(String(8), default="pl")
    city: Mapped[str | None] = mapped_column(String(120))
    postal_code: Mapped[str | None] = mapped_column(String(10))
    # Explicit consent timestamps (RODO/GDPR). Health-related data (allergies, diet) requires consent.
    consent_health_data_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    consent_ai_processing_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    preferences: Mapped["UserPreferences"] = relationship(
        back_populates="user", uselist=False, cascade="all, delete-orphan"
    )


class UserPreferences(TimestampMixin, Base):
    __tablename__ = "user_preferences"
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    onboarding_step: Mapped[int] = mapped_column(Integer, default=0)
    onboarding_completed: Mapped[bool] = mapped_column(Boolean, default=False)
    # Strict diet (hard constraint) vs soft preferences.
    diet_type: Mapped[str] = mapped_column(String(32), default="none")
    diet_preferences: Mapped[list] = mapped_column(JSON, default=list)
    cooking_styles: Mapped[list] = mapped_column(JSON, default=list)
    meal_types: Mapped[list] = mapped_column(JSON, default=lambda: ["breakfast", "lunch", "dinner"])
    plan_days: Mapped[list] = mapped_column(JSON, default=lambda: [0, 1, 2, 3, 4, 5, 6])
    cook_days: Mapped[list] = mapped_column(JSON, default=lambda: [0, 1, 2, 3, 4, 5, 6])
    max_total_minutes: Mapped[int | None] = mapped_column(Integer)
    optimization_mode: Mapped[str] = mapped_column(String(32), default="balanced")
    max_stores: Mapped[int] = mapped_column(Integer, default=2)
    allow_over_budget: Mapped[bool] = mapped_column(Boolean, default=False)
    notifications: Mapped[dict] = mapped_column(JSON, default=dict)
    quiet_hours: Mapped[dict] = mapped_column(JSON, default=lambda: {"from": "22:00", "to": "07:00"})

    user: Mapped[User] = relationship(back_populates="preferences")


class NutritionGoal(TimestampMixin, Base):
    __tablename__ = "nutrition_goals"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), unique=True)
    mode: Mapped[str] = mapped_column(String(16), default="none")  # none | manual | estimated
    goal: Mapped[str | None] = mapped_column(String(16))  # maintain | gain | lose (adults only)
    kcal: Mapped[int | None] = mapped_column(Integer)
    protein_g: Mapped[int | None] = mapped_column(Integer)
    fat_g: Mapped[int | None] = mapped_column(Integer)
    carbs_g: Mapped[int | None] = mapped_column(Integer)
    fiber_g: Mapped[int | None] = mapped_column(Integer)


class Budget(TimestampMixin, Base):
    __tablename__ = "budgets"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), unique=True)
    amount_grosze: Mapped[int] = mapped_column(Integer)
    period: Mapped[str] = mapped_column(String(16), default="week")  # day | week | two_weeks | month


class Household(TimestampMixin, Base):
    __tablename__ = "households"
    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(120), default="Dom")
    owner_user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    invite_code: Mapped[str | None] = mapped_column(String(16), unique=True)

    members: Mapped[list["HouseholdMember"]] = relationship(
        back_populates="household", cascade="all, delete-orphan", order_by="HouseholdMember.id"
    )


class HouseholdMember(TimestampMixin, Base):
    """An *eating profile* in a household. May optionally be linked to an app user (family mode)."""

    __tablename__ = "household_members"
    id: Mapped[int] = mapped_column(primary_key=True)
    household_id: Mapped[int] = mapped_column(ForeignKey("households.id", ondelete="CASCADE"), index=True)
    user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"))
    name: Mapped[str] = mapped_column(String(80))
    age_group: Mapped[str] = mapped_column(String(16), default="adult")  # adult | teen | child
    # User-configured portion size in percent of a standard recipe serving (100 = 1 serving).
    # Deliberately user-editable: we do not apply a medical norm for children.
    portion_pct: Mapped[int] = mapped_column(Integer, default=100)
    custom_allergens: Mapped[list] = mapped_column(JSON, default=list)
    preferences: Mapped[list] = mapped_column(JSON, default=list)

    household: Mapped[Household] = relationship(back_populates="members")


class HouseholdPermission(TimestampMixin, Base):
    __tablename__ = "household_permissions"
    __table_args__ = (UniqueConstraint("household_id", "user_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    household_id: Mapped[int] = mapped_column(ForeignKey("households.id", ondelete="CASCADE"), index=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    role: Mapped[str] = mapped_column(String(16), default="editor")  # owner | editor | viewer


class MemberAllergy(Base):
    __tablename__ = "user_allergies"
    __table_args__ = (UniqueConstraint("member_id", "allergen_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    member_id: Mapped[int] = mapped_column(ForeignKey("household_members.id", ondelete="CASCADE"), index=True)
    allergen_id: Mapped[int] = mapped_column(ForeignKey("allergens.id", ondelete="CASCADE"))
    # If true, products/ingredients that "may contain" traces are also excluded.
    avoid_traces: Mapped[bool] = mapped_column(Boolean, default=True)


class ExcludedIngredient(Base):
    __tablename__ = "excluded_ingredients"
    __table_args__ = (UniqueConstraint("member_id", "ingredient_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    member_id: Mapped[int] = mapped_column(ForeignKey("household_members.id", ondelete="CASCADE"), index=True)
    ingredient_id: Mapped[int] = mapped_column(ForeignKey("ingredients.id", ondelete="CASCADE"))


class UserStore(Base):
    __tablename__ = "user_stores"
    __table_args__ = (UniqueConstraint("user_id", "store_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    store_id: Mapped[int] = mapped_column(ForeignKey("stores.id", ondelete="CASCADE"))


class UserLoyaltyProgram(Base):
    __tablename__ = "user_loyalty_programs"
    __table_args__ = (UniqueConstraint("user_id", "loyalty_program_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    loyalty_program_id: Mapped[int] = mapped_column(ForeignKey("loyalty_programs.id", ondelete="CASCADE"))
    # Whether the user is willing to activate coupons in the store's app.
    activates_coupons: Mapped[bool] = mapped_column(Boolean, default=False)


class UserEquipment(Base):
    __tablename__ = "user_equipment"
    __table_args__ = (UniqueConstraint("user_id", "equipment_code"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    equipment_code: Mapped[str] = mapped_column(ForeignKey("kitchen_equipment.code", ondelete="CASCADE"))


class IdempotencyKey(Base):
    __tablename__ = "idempotency_keys"
    __table_args__ = (UniqueConstraint("user_id", "key"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    key: Mapped[str] = mapped_column(String(80))
    response: Mapped[dict] = mapped_column(JSON)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))


class AuditLog(Base):
    __tablename__ = "audit_logs"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"), index=True)
    action: Mapped[str] = mapped_column(String(64))
    entity: Mapped[str] = mapped_column(String(64))
    entity_id: Mapped[str | None] = mapped_column(String(64))
    before: Mapped[dict | None] = mapped_column(JSON)
    after: Mapped[dict | None] = mapped_column(JSON)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
