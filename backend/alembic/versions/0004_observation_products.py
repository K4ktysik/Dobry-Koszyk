"""price observations for generic and user-named products (not only recipe ingredients)

Revision ID: 0004
Revises: 0003
Create Date: 2026-12-01
"""

import sqlalchemy as sa
from alembic import op

revision = "0004"
down_revision = "0003"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.alter_column("price_observations", "ingredient_id", existing_type=sa.Integer(), nullable=True)
    op.add_column("price_observations", sa.Column("generic_code", sa.String(64), nullable=True))
    op.add_column("price_observations", sa.Column("product_name", sa.String(160), nullable=True))
    op.create_index("ix_price_observations_generic_code", "price_observations", ["generic_code"])


def downgrade() -> None:
    op.drop_index("ix_price_observations_generic_code", table_name="price_observations")
    op.drop_column("price_observations", "product_name")
    op.drop_column("price_observations", "generic_code")
    op.execute("DELETE FROM price_observations WHERE ingredient_id IS NULL")
    op.alter_column("price_observations", "ingredient_id", existing_type=sa.Integer(), nullable=False)
