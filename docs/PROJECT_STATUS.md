# Project status

_Last updated: 2026-11-30 (iteration 5 — my prices)._ Read this first; it lets a new agent continue without re-research.

## Iteration 5 — my prices
Users can record the price they actually paid (shopping list → tap the price). These prices rank above all other
sources (D-022) and make the next plans precise for their stores. Next: receipt OCR (S6-02) to capture a whole receipt at
once; merge of the 1 000 Codex recipes (branch `work`, not yet pushed to GitHub — S3-12).

## Iteration 4 — open data
Daily sync of **real crowd-observed prices (Open Prices)** and **product data (Open Food Facts)** into dated
snapshots (`data/snapshots/`); 30 of 94 ingredients now have real, dated prices (rest: labelled demo). GUS average
prices need a free API key (K-23). Details: DATA_SOURCES_RESEARCH.md §Field reconnaissance.

## Architecture change in iteration 3
The app is now **offline-first without an account** (D-017/D-018): bundled catalog + price snapshot, all user data
on the device, planner in Dart. Online is optional: "Update prices" and "More precise plan online" (stateless
`POST /api/v1/optimize`). See ARCHITECTURE.md §Offline-first.

## Current stage
Stages 0–2 and 4 are largely done; Stage 3 (catalog) has an MVP dataset; Stage 5 has the provider architecture,
the promotion engine and manual import, but **no real store integration** (blocked on licensing, S0-04);
Stages 6–9 are partially started. The MVP user flow (spec §34, steps 1–12) works end-to-end with demo data.

- **Last completed task:** S3-11 — catalog extended to 103 recipes / 94 ingredients; S4-25 greedy heuristic
  (fixes optimizer timeouts with the larger catalog); S3-19 seed validation tests.
- **Next task:** S11-08 (improve the on-device optimiser — offline plans can be ~20 % pricier than the exact online plan),
  then S6-01 (barcode scanner, online), S9-02 (release signing). Licensed price source (S0-04) remains an owner decision.

## Done (verified)
| Area | State | Evidence |
|---|---|---|
| Data model | 45 tables, Alembic `0001`, `alembic check` clean, up/down tested | CI step, manual |
| Pricing engine | percent, fixed, 1+1/2+1/3+1, nth item, multi-buy, bundle, max/min qty, loyalty, coupon, day-of-week, region, basket threshold, no stacking | `tests/test_pricing.py` (22) |
| Optimizer | CP-SAT menu+basket, whole packages, pantry (+ per-item bonus in pantry mode), store limit, budget, modes, variety, two-phase solve warm-started by a greedy heuristic (verified fallback), explanations | `tests/test_optimizer.py` (13), API tests |
| Catalog | 103 own recipes (PL/EN/RU), 94 ingredients, demo prices for all ingredients | `tests/test_seeds.py` (2) |
| API | auth (guest/register/login/upgrade), profiles/onboarding, reference, stores, ingredients, recipes, meal plans, shopping lists (+offline sync), pantry (+undo), promotions, prices/compare, barcode, households, admin | `tests/test_api_scenarios.py` (29), `tests/test_imports.py` (5) |
| Mobile | 15-step onboarding, menu, recipe + cooking mode, shopping list (offline outbox), pantry, promotions, profile, PL/EN/RU, light/dark, tablet rail | `flutter analyze` clean, `flutter test` (13), Playwright E2E on web build |
| Admin panel | login, providers status/refresh, CSV/JSON import, moderation, audit log, stats | Playwright E2E |
| Infra | Dockerfile (builds & boots), compose (db, redis, api, worker, backup), CI workflow, backups | manual `docker build/run` |

## Not done / limitations (see KNOWN_ISSUES.md)
- No real store prices (no licensed source). Demo + manual import only.
- Android APK builds in GitHub Actions (first run green, artifact `android-apk`), but is **not device-tested**; server address defaults to `http://192.168.1.10:8000` and can be changed in the app (Profile → Server address, or on the connection-error screen). iOS not built (needs macOS).
- Optimizer reports a large *bound* gap (50–75 %) on 21-slot plans with 103 recipes; plans are valid and varied but optimality is not proven.
- Nutrition values are approximate, unverified reference values; no recipe photos yet.
- Not implemented: receipt OCR, barcode scanner UI, statistics, push notifications, LLM integration, recipe admin CRUD, feature flags, error monitoring.

## Run commands
```
pg_ctlcluster 16 main start                       # cloud container
cd backend && .venv/bin/alembic upgrade head && .venv/bin/python -m app.seeds.loader
.venv/bin/uvicorn app.main:app --port 8000        # API + /admin
.venv/bin/python -m app.cli create-admin admin@example.org 'long-password-123'
cd apps/mobile && flutter test && flutter build web --no-web-resources-cdn --dart-define=API_BASE_URL=http://localhost:8000 --dart-define=E2E=true
```

## Test results (2026-11-30, iteration 3)
- Backend (iteration 4): `81 passed`; Flutter: 26 passed.
- Backend (iteration 3): `75 passed` (pytest, Postgres 16), ruff clean.
- Mobile: `flutter analyze` clean; `flutter test` 26 passed incl. pricing parity (400 golden cases), on-device planner scenarios, offline plan generation in the widget tree.
- Browser E2E with the backend **stopped**: full offline flow passed. With the backend running: price update + exact online plan passed.
- Mobile: `flutter analyze` — no issues; `flutter test` — 13 passed.
- Browser E2E (web build vs real API): full flow onboarding → plan → recipe → shopping → pantry → promotions passed; admin import/moderation passed.
- GitHub Actions: run #1 green (backend tests, migrations up/down, flutter analyze/test, APK + web builds).
- Docker: image built and started (migrations + seeds + API healthy). Compose stack not run as a whole.

## External dependencies
PostgreSQL 16, Redis (optional), OR-Tools 9.15, FastAPI 0.165, SQLAlchemy 2.1, Flutter 3.50.1 / Dart 3.14,
Riverpod 3.5, GoRouter 18, Dio 5.11, material_ui 1.x. Open Food Facts (optional, no key).

## Environment constraints seen in the dev container
`dl.google.com` blocked (no Android SDK); Docker build needs the proxy CA (only in this sandbox);
`flutter` runs as root (warning only).
