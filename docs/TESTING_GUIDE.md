# Testing guide

## Backend (pytest, real PostgreSQL)
```
pg_ctlcluster 16 main start          # or docker compose up db
createdb dobry_koszyk_test           # owner dk/dk, or set DK_TEST_DATABASE_URL
cd backend && .venv/bin/pytest -q
```
`tests/conftest.py` recreates the schema, seeds reference + demo data, freezes the clock at Monday
2026-12-07 10:00 Europe/Warsaw and uses one solver worker (deterministic). Suites:
- `test_pricing.py` — promotion math (1+1, 2+1, 3+1, nth item, limits, loyalty, coupons, days, region, thresholds, no stacking).
- `test_optimizer.py` — whole packages, pantry, budget, store limit, variety, locks.
- `test_api_scenarios.py` — spec §35: budgets 100/200/500, family portions, vegan, multiple allergies, no oven,
  exclusions, pantry (insufficient/expired/unknown), promotions/loyalty/coupons, replace dish, portions,
  cooked → pantry, single store, store without data, comparison, idempotency, offline sync, foreign data,
  family roles, pantry undo, recipe scaling, export/delete. `check_math` verifies money invariants.
- `test_imports.py` — CSV/JSON validation, matching & moderation, unavailable providers.

## Mobile
`cd apps/mobile && flutter analyze && flutter test` — widget tests use a fake Dio adapter (`test/helpers.dart`).

## Browser E2E (real API + web build)
```
cd backend && .venv/bin/uvicorn app.main:app --port 8000
cd apps/mobile && flutter build web --no-web-resources-cdn --dart-define=API_BASE_URL=http://localhost:8000 --dart-define=E2E=true
cd build/web && python3 -m http.server 8080
node scripts/e2e/flow.js     # onboarding → plan → recipe → shopping → pantry → promotions (screenshots)
node scripts/e2e/admin.js    # admin login → import → moderation (needs an admin user)
```
`E2E=true` exposes Flutter's semantics tree to Playwright.

## Not yet covered
Android/iOS device tests, golden tests, load tests, security scanning (see checklist S8-*).
