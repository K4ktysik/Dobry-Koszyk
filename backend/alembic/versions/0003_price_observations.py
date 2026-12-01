"""crowd price observations (shared with user consent)

Revision ID: 0003
Revises: 0002
Create Date: 2026-12-01
"""

import sqlalchemy as sa
from alembic import op

revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "price_observations",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("device_hash", sa.String(64), nullable=False),
        sa.Column("ingredient_id", sa.Integer(), sa.ForeignKey("ingredients.id", ondelete="CASCADE"), nullable=False),
        sa.Column("store_id", sa.Integer(), sa.ForeignKey("stores.id", ondelete="CASCADE"), nullable=True),
        sa.Column("store_name", sa.String(120), nullable=True),
        sa.Column("store_osm_id", sa.String(32), nullable=True),
        sa.Column("package_milli", sa.Integer(), nullable=False),
        sa.Column("price_grosze", sa.Integer(), nullable=False),
        sa.Column("regular_price_grosze", sa.Integer(), nullable=True),
        sa.Column("discounted", sa.Boolean(), nullable=False),
        sa.Column("loyalty_card", sa.Boolean(), nullable=False),
        sa.Column("source", sa.String(16), nullable=False),
        sa.Column("observed_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("received_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("status", sa.String(16), nullable=False),
        sa.Column("status_reason", sa.String(64), nullable=True),
        sa.CheckConstraint("price_grosze > 0", name="ck_observation_price_positive"),
        sa.CheckConstraint("package_milli > 0", name="ck_observation_package_positive"),
    )
    op.create_index("ix_price_observations_device_hash", "price_observations", ["device_hash"])
    op.create_index("ix_price_observations_ingredient_id", "price_observations", ["ingredient_id"])
    op.create_index("ix_price_observations_status", "price_observations", ["status"])
    op.create_index("ix_observation_store_ingredient", "price_observations", ["store_id", "ingredient_id", "observed_at"])


def downgrade() -> None:
    op.drop_table("price_observations")
