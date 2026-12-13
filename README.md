# Dobry Koszyk

Personal meal & grocery planner for the Polish market (working name — configurable via `DK_APP_NAME` /
`--dart-define=APP_NAME`). It builds a weekly menu and a shopping list that respect the budget, prices and
promotions, household size and portions, allergies (strictly), diet, kitchen equipment, cooking time and
what is already at home — using a mathematical optimizer (Google OR-Tools CP-SAT), not an LLM.

> **Prices:** no Polish grocery chain currently offers a public, licensed price API (see
> [docs/DATA_SOURCES_RESEARCH.md](docs/DATA_SOURCES_RESEARCH.md)). The app ships with a clearly labelled
> **DEMO** price dataset and a working **manual CSV/JSON import**. Demo prices are never presented as real.

## What works today (MVP)

Onboarding (15 steps, saved server-side) → menu generation (CP-SAT, whole-package costs, promotions,
pantry, budget) → recipes (scaling, nutrition, cost, allergens, cooking mode) → replace a dish / change
portions (basket re-optimised) → shopping list (offline queue, grouping, export) → check items → move them
to the virtual fridge → mark meals cooked (pantry write-off with undo). Plus store comparison, promotions
with eligibility (loyalty card / coupon / day), family sharing with roles, RODO export/delete, admin panel.
Details and limits: [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md).

## Repository layout

```
apps/mobile/      Flutter app (Android, iOS, web demo) — Riverpod, GoRouter, Dio, ARB l10n PL/EN/RU
apps/admin/       Web admin panel (static, served by the API at /admin)
backend/          FastAPI + SQLAlchemy + Alembic + OR-Tools; tests in backend/tests
  app/api/v1      REST endpoints (/api/v1/…)
  app/services    pricing engine, planner, recipe filter, pantry, shopping, imports
  app/optimizer   CP-SAT model
  app/providers   data-source adapters (demo, manual import, store stubs, Open Food Facts)
  app/workers     scheduler for provider refresh
data/seeds        reference data, 110 ingredients, 1,103 recipes, demo products
infrastructure/   Dockerfile(s)
scripts/          dev setup, backups, l10n & checklist generators, browser E2E
docs/             all project documentation
```

## Offline-first

The mobile app works **without internet and without an account**: the catalog and a price snapshot are bundled,
all your data stays on the phone and the menu is computed on the device. The server is optional — it provides
fresh approximate prices ("Update prices") and an optional exact online plan. See
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md#offline-first-since-030-decision-d-017).

## Quick start (Docker)

```bash
cp .env.example .env
```

```bash
docker compose up --build
```

API: http://localhost:8000/api/docs · Admin: http://localhost:8000/admin (create an admin first):

```bash
docker compose exec api python -m app.cli create-admin admin@example.org 'a-long-password-123'
```

## Quick start (local, no Docker)

Requires Python 3.12+, PostgreSQL 16, Flutter 3.50+.

```bash
./scripts/dev_setup.sh
```

```bash
cd backend && .venv/bin/uvicorn app.main:app --reload
```

```bash
cd apps/mobile && flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

## Testing the APK on a phone (same Wi-Fi)

**Windows server (for all users): see [docs/WINDOWS_SERVER.md](docs/WINDOWS_SERVER.md)** — one PowerShell command (`scripts/windows/server.ps1 start`).

**Telegram bot + Mini App: see [docs/TELEGRAM.md](docs/TELEGRAM.md)** — `scripts/windows/server.ps1 telegram -Token <token from @BotFather>`.

1. Start the backend reachable from the network: `docker compose up` (port 8000 on all interfaces) or
   `cd backend && .venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000`. Allow port 8000 in the firewall.
2. Find the computer's LAN IP (`ipconfig` on Windows, `ip addr` / `ifconfig` on Linux/macOS).
3. Download the `android-apk` artifact from GitHub Actions (or run the CI workflow manually with your address),
   install it, and if needed set **Profile → Server address** (also offered on the connection-error screen).

## Tests

```bash
cd backend && .venv/bin/pytest
```

```bash
cd apps/mobile && flutter analyze && flutter test
```

See [docs/TESTING_GUIDE.md](docs/TESTING_GUIDE.md) for the browser E2E flow.

## Documentation

Start with [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md), then
[ARCHITECTURE](docs/ARCHITECTURE.md) · [MEAL_OPTIMIZER](docs/MEAL_OPTIMIZER.md) ·
[DATABASE_SCHEMA](docs/DATABASE_SCHEMA.md) · [API](docs/API_DOCUMENTATION.md) ·
[DEVELOPMENT_CHECKLIST](docs/DEVELOPMENT_CHECKLIST.md) · [DECISIONS](docs/DECISIONS.md) ·
[KNOWN_ISSUES](docs/KNOWN_ISSUES.md). Agent instructions: [AGENTS.md](AGENTS.md), [CLAUDE.md](CLAUDE.md).
