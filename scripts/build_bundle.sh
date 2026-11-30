#!/usr/bin/env bash
# Rebuild the offline catalog bundled into the mobile app (apps/mobile/assets/catalog/*.json)
# from a CLEAN database: migrations + seeds + demo prices only (no manual/test imports).
# Requires a local PostgreSQL where the current user can create databases (see TESTING_GUIDE).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
DB=${BUNDLE_DB:-dk_bundle_build}
PGURL=${BUNDLE_PG:-postgresql+psycopg://dk:dk@localhost:5432}
psql "${PGURL/+psycopg/}/postgres" -qc "DROP DATABASE IF EXISTS $DB" -c "CREATE DATABASE $DB"
cd "$ROOT/backend"
export DK_DATABASE_URL="$PGURL/$DB"
.venv/bin/alembic upgrade head >/dev/null
.venv/bin/python -m app.seeds.loader
if [ "${WITH_OPEN_DATA:-1}" = "1" ]; then
  # Real observed prices (Open Prices) + product data (Open Food Facts), ODbL — attribution shown in the app.
  .venv/bin/python -m app.cli daily-sync "$ROOT/data/snapshots" >/dev/null || echo "WARN: open-data sync failed; bundle has demo prices only"
fi
.venv/bin/python -m app.services.bundle "$ROOT/apps/mobile/assets/catalog"
