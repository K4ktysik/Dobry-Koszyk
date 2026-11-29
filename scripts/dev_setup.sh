#!/usr/bin/env bash
# Local development without Docker: Python venv, migrations, seeds, Flutter packages.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT/backend"
python3 -m venv .venv
.venv/bin/pip install -q -e ".[dev]"
.venv/bin/alembic upgrade head
.venv/bin/python -m app.seeds.loader
if command -v flutter >/dev/null; then (cd "$ROOT/apps/mobile" && flutter pub get && flutter gen-l10n); fi
echo "Run API:    cd backend && .venv/bin/uvicorn app.main:app --reload"
echo "Run tests:  cd backend && .venv/bin/pytest"
