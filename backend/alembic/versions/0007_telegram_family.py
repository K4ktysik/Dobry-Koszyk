"""Telegram: free receipts (daily anti-abuse limit instead of a monthly quota), Premium families

Revision ID: 0007
Revises: 0006
Create Date: 2026-12-14
"""

import sqlalchemy as sa
from alembic import op

revision = "0007"
down_revision = "0006"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "tg_families",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("owner_id", sa.BigInteger(), nullable=False),
        sa.Column("invite_code", sa.String(16), nullable=False),
        sa.Column("snapshot", sa.JSON()),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True)),
        sa.ForeignKeyConstraint(
            ["owner_id"], ["tg_accounts.tg_user_id"], ondelete="CASCADE", name="tg_families_owner_id_fkey"
        ),
        sa.UniqueConstraint("owner_id"),
        sa.UniqueConstraint("invite_code"),
    )
    op.add_column("tg_accounts", sa.Column("family_id", sa.Integer()))
    op.create_foreign_key(
        "tg_accounts_family_id_fkey", "tg_accounts", "tg_families", ["family_id"], ["id"], ondelete="SET NULL"
    )
    op.create_index("ix_tg_accounts_family_id", "tg_accounts", ["family_id"])
    op.add_column("tg_accounts", sa.Column("receipts_day", sa.Date()))
    op.drop_column("tg_accounts", "receipt_credits")
    op.drop_column("tg_accounts", "receipts_month")


def downgrade() -> None:
    op.add_column("tg_accounts", sa.Column("receipts_month", sa.String(7)))
    op.add_column("tg_accounts", sa.Column("receipt_credits", sa.Integer(), nullable=False, server_default="0"))
    op.drop_column("tg_accounts", "receipts_day")
    op.drop_index("ix_tg_accounts_family_id", "tg_accounts")
    op.drop_constraint("tg_accounts_family_id_fkey", "tg_accounts", type_="foreignkey")
    op.drop_column("tg_accounts", "family_id")
    op.drop_table("tg_families")
