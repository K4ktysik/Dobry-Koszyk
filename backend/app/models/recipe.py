from decimal import Decimal

from sqlalchemy import JSON, Boolean, ForeignKey, Integer, Numeric, String, Text, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.db import Base
from app.models.base import TimestampMixin


class RecipeCategory(Base):
    __tablename__ = "recipe_categories"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(32), unique=True)
    names: Mapped[dict] = mapped_column(JSON)


class RecipeCategoryLink(Base):
    __tablename__ = "recipe_category_links"
    __table_args__ = (UniqueConstraint("recipe_id", "category_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    recipe_id: Mapped[int] = mapped_column(ForeignKey("recipes.id", ondelete="CASCADE"), index=True)
    category_id: Mapped[int] = mapped_column(ForeignKey("recipe_categories.id", ondelete="CASCADE"))


class Recipe(TimestampMixin, Base):
    __tablename__ = "recipes"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(64), unique=True)
    servings: Mapped[int] = mapped_column(Integer, default=2)
    difficulty: Mapped[int] = mapped_column(Integer, default=1)  # 1 easy .. 3 hard
    prep_minutes: Mapped[int] = mapped_column(Integer, default=10)
    cook_minutes: Mapped[int] = mapped_column(Integer, default=10)
    meal_types: Mapped[list] = mapped_column(JSON, default=list)
    cuisine: Mapped[str | None] = mapped_column(String(32))
    tags: Mapped[list] = mapped_column(JSON, default=list)
    image_url: Mapped[str | None] = mapped_column(String(512))
    fridge_days: Mapped[int | None] = mapped_column(Integer)
    freezable: Mapped[bool] = mapped_column(Boolean, default=False)
    # Content provenance: own | licensed | ai_draft. ai_draft is never shown as verified.
    source: Mapped[str] = mapped_column(String(16), default="own")
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False)
    is_published: Mapped[bool] = mapped_column(Boolean, default=True)

    translations: Mapped[list["RecipeTranslation"]] = relationship(cascade="all, delete-orphan")
    ingredients: Mapped[list["RecipeIngredient"]] = relationship(
        cascade="all, delete-orphan", order_by="RecipeIngredient.position"
    )
    steps: Mapped[list["RecipeStep"]] = relationship(cascade="all, delete-orphan", order_by="RecipeStep.position")
    equipment: Mapped[list["RecipeEquipment"]] = relationship(cascade="all, delete-orphan")


class RecipeTranslation(Base):
    __tablename__ = "recipe_translations"
    __table_args__ = (UniqueConstraint("recipe_id", "lang"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    recipe_id: Mapped[int] = mapped_column(ForeignKey("recipes.id", ondelete="CASCADE"), index=True)
    lang: Mapped[str] = mapped_column(String(8))
    title: Mapped[str] = mapped_column(String(160))
    description: Mapped[str | None] = mapped_column(Text)
    storage_notes: Mapped[str | None] = mapped_column(Text)


class RecipeIngredient(Base):
    __tablename__ = "recipe_ingredients"
    id: Mapped[int] = mapped_column(primary_key=True)
    recipe_id: Mapped[int] = mapped_column(ForeignKey("recipes.id", ondelete="CASCADE"), index=True)
    ingredient_id: Mapped[int] = mapped_column(ForeignKey("ingredients.id", ondelete="RESTRICT"), index=True)
    position: Mapped[int] = mapped_column(Integer, default=0)
    # Quantity for recipe.servings servings, in the ingredient's base unit.
    quantity: Mapped[Decimal] = mapped_column(Numeric(10, 3))
    is_optional: Mapped[bool] = mapped_column(Boolean, default=False)
    note: Mapped[dict | None] = mapped_column(JSON)


class RecipeStep(Base):
    __tablename__ = "recipe_steps"
    id: Mapped[int] = mapped_column(primary_key=True)
    recipe_id: Mapped[int] = mapped_column(ForeignKey("recipes.id", ondelete="CASCADE"), index=True)
    position: Mapped[int] = mapped_column(Integer)
    text: Mapped[dict] = mapped_column(JSON)  # {"pl": ..., "en": ..., "ru": ...}
    timer_seconds: Mapped[int | None] = mapped_column(Integer)
    ingredient_codes: Mapped[list] = mapped_column(JSON, default=list)


class RecipeEquipment(Base):
    __tablename__ = "recipe_equipment"
    id: Mapped[int] = mapped_column(primary_key=True)
    recipe_id: Mapped[int] = mapped_column(ForeignKey("recipes.id", ondelete="CASCADE"), index=True)
    equipment_code: Mapped[str] = mapped_column(ForeignKey("kitchen_equipment.code"))
    # Verified alternative method, e.g. oven → air fryer with adjusted instructions.
    alternative_code: Mapped[str | None] = mapped_column(ForeignKey("kitchen_equipment.code"))
    alternative_note: Mapped[dict | None] = mapped_column(JSON)


class FavoriteRecipe(Base):
    __tablename__ = "favorite_recipes"
    __table_args__ = (UniqueConstraint("user_id", "recipe_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    recipe_id: Mapped[int] = mapped_column(ForeignKey("recipes.id", ondelete="CASCADE"))


class RecipeRating(Base):
    __tablename__ = "recipe_ratings"
    __table_args__ = (UniqueConstraint("user_id", "recipe_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    recipe_id: Mapped[int] = mapped_column(ForeignKey("recipes.id", ondelete="CASCADE"))
    rating: Mapped[int] = mapped_column(Integer)
    comment: Mapped[str | None] = mapped_column(Text)
