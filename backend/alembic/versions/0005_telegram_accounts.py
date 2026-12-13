"""Telegram Mini App users and their synced app data

Revision ID: 0005
Revises: 0004
Create Date: 2026-12-13
"""

import sqlalchemy as sa
from alembic import op

revision = "0005"
down_revision = "0004"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "tg_accounts",
        sa.Column("tg_user_id", sa.BigInteger(), primary_key=True, autoincrement=False),
        sa.Column("first_name", sa.String(128)),
        sa.Column("username", sa.String(64)),
        sa.Column("language_code", sa.String(16)),
        sa.Column("chat_id", sa.BigInteger()),
        sa.Column("snapshot", sa.JSON()),
        sa.Column("snapshot_bytes", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("snapshot_updated_at", sa.DateTime(timezone=True)),
        sa.Column("last_seen_at", sa.DateTime(timezone=True)),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
    )


def downgrade() -> None:
    op.drop_table("tg_accounts")
