"""Telegram: receipts via the bot, Stars payments, reminders, ad sources

Revision ID: 0006
Revises: 0005
Create Date: 2026-12-13
"""

import sqlalchemy as sa
from alembic import op

revision = "0006"
down_revision = "0005"
branch_labels = None
depends_on = None

_COLUMNS = [
    sa.Column("source", sa.String(64)),
    sa.Column("premium_until", sa.DateTime(timezone=True)),
    sa.Column("receipt_credits", sa.Integer(), nullable=False, server_default="0"),
    sa.Column("receipts_month", sa.String(7)),
    sa.Column("receipts_used", sa.Integer(), nullable=False, server_default="0"),
    sa.Column("reminders", sa.Boolean(), nullable=False, server_default=sa.true()),
    sa.Column("price_alerts", sa.Boolean(), nullable=False, server_default=sa.true()),
    sa.Column("last_reminder_on", sa.Date()),
    sa.Column("last_alert_on", sa.Date()),
    sa.Column("alerted", sa.JSON()),
    sa.Column("blocked", sa.Boolean(), nullable=False, server_default=sa.false()),
]


def upgrade() -> None:
    for c in _COLUMNS:
        op.add_column("tg_accounts", c)
    op.create_table(
        "tg_receipts",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column(
            "tg_user_id", sa.BigInteger(), sa.ForeignKey("tg_accounts.tg_user_id", ondelete="CASCADE"), nullable=False
        ),
        sa.Column("text", sa.Text(), nullable=False),
        sa.Column("via", sa.String(8), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_tg_receipts_tg_user_id", "tg_receipts", ["tg_user_id"])
    op.create_table(
        "tg_payments",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("tg_user_id", sa.BigInteger(), nullable=False),
        sa.Column("product", sa.String(32), nullable=False),
        sa.Column("stars", sa.Integer(), nullable=False),
        sa.Column("charge_id", sa.String(128), nullable=False, unique=True),
        sa.Column("recurring", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("source", sa.String(64)),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("refunded_at", sa.DateTime(timezone=True)),
    )
    op.create_index("ix_tg_payments_tg_user_id", "tg_payments", ["tg_user_id"])


def downgrade() -> None:
    op.drop_table("tg_payments")
    op.drop_table("tg_receipts")
    for c in reversed(_COLUMNS):
        op.drop_column("tg_accounts", c.name)
