# CLAUDE.md

Claude Code: follow **[AGENTS.md](AGENTS.md)** — it is the single source of the project rules (product rules,
engineering rules, report format). Current state and next steps: **[docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md)**.

Useful commands:

- Backend tests: `cd backend && .venv/bin/pytest -q` (Postgres test DB `dobry_koszyk_test`, override with
  `DK_TEST_DATABASE_URL`); lint: `.venv/bin/ruff check app tests && .venv/bin/ruff format --check app tests`.
- Start Postgres in a fresh cloud container: `pg_ctlcluster 16 main start`.
- Run API: `cd backend && .venv/bin/uvicorn app.main:app --reload` (seed first: `python -m app.seeds.loader`).
- Mobile: `cd apps/mobile && flutter analyze && flutter test`; web build for E2E:
  `flutter build web --no-web-resources-cdn --dart-define=API_BASE_URL=http://localhost:8000 --dart-define=E2E=true`.
- Regenerate ARB files: `python scripts/l10n_source.py && (cd apps/mobile && flutter gen-l10n)`.
- Regenerate checklist: `python scripts/checklist_source.py`.
