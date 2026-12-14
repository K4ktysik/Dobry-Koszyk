# Project status

_Last updated: 2026-12-14 (iteration 15 — free receipts, Premium Family, tips)._ Read this first; it lets a new agent continue without re-research.

## Iteration 15 — free receipts, Premium Family, tips (D-040, D-041)
- Server: `services/family.py` (create/join/leave/remove, snapshot overlay/absorb), `services/premium.py` (Premium
  Family + tips, daily receipt limit), migration 0007, family endpoints `/tg/family*`, bot `/start fam_<code>`,
  `/donate`, texts. Mobile: `engine/spending.dart` + `purchases` document, `features/profile/spending_screen.dart`,
  new Premium screen (family, tips), pull every 30 s in a family.
- Verified: backend 109 tests, Flutter 79; browser E2E with two signed Telegram users: the member sees the owner's
  pantry instead of his own, and a change made by the owner appeared in his open app after 21 s.
- Owner: nothing new in `.env` is required (defaults); optional `DK_TELEGRAM_TIP_STARS`, `DK_TELEGRAM_RECEIPTS_PER_DAY`.

## Iteration 14 — Telegram stages 2–5 (docs/TELEGRAM.md, docs/LAUNCH.md)
- Server: `services/ocr.py` (Tesseract), `services/premium.py` (quota, Stars products, payments), `services/reminders.py`
  (expiry, promotions), migration 0006 (`tg_receipts`, `tg_payments`, premium/reminder columns), bot rewritten
  (`bot/__init__.py` handlers + `daily_messages`, `bot/texts.py`), endpoints `/tg/settings`, `/tg/receipts/ocr`,
  `/tg/receipts/{id}`, `/tg/invoice`, page `/terms`. Docker image installs tesseract-ocr-pol.
- Mobile: `remoteOcr` hook (server OCR in the Mini App), `?receipt=<id>` opens the review screen, Premium screen
  (`features/profile/premium_screen.dart`), parser tolerant of Tesseract slips (also in Lite).
- Verified: backend 107 tests (real Tesseract on a rendered receipt), Flutter 75 + Lite 14; E2E in Chromium: real
  receipt photo → bot handler → button → Mini App review screen. Not verified: real payments (need a live bot).
- Owner: set `DK_TELEGRAM_ADMIN_ID`, test a purchase + `/refund` yourself before launch (LAUNCH.md).

## Iteration 13 — Telegram bot + Mini App, stage 1 (docs/TELEGRAM.md)
- Server: `api/v1/telegram.py`, `services/telegram.py` (initData), `models/telegram.py` + migration 0005, `bot/`,
  `core/privacy.py`; web app served at `/app/`. Mobile: `core/telegram/*`, Telegram sync in `SyncNotifier`, restore
  before onboarding in `main.dart`. Docker: web build stage, `tunnel` + `bot` (profile `telegram`).
- Verified locally: Mini App in Chromium with signed initData → restored from the server before onboarding, plan
  pushed back within 30 s. Tests: backend 99, Flutter 72 (+lite 14). Docker image is checked in CI (`docker` job).
- Owner: create the bot (@BotFather) and run `server.ps1 telegram -Token …`; set DK_PRIVACY_CONTROLLER.
- Next stages: 2) receipts via the bot (server OCR), 3) expiry reminders/price alerts from the bot,
  4) Telegram Stars (subscription + one-off), 5) launch texts and channels.

## Iteration 12 — Dobry Koszyk Lite (`apps/lite`)
- Offline app: pantry, receipts → pantry + own prices, shopping list totals per store, spending, loyalty cards,
  scanner, reminders, backup file + Auto Backup + Google Drive (D-033, D-034). Same applicationId/signing key as the
  full app; migrates its data on first start. CI job `lite` → artifact `android-apk-lite`.
- Sources: `lib/engine/{catalog,ledger,receipt}.dart`, `lib/data/{store,sync,providers}.dart`, `lib/features/*`;
  strings `scripts/lite_l10n_source.py`, products `scripts/lite_products_source.py`. Tests: lite 14 (8 logic + 6 UI).
- Next: owner tests the APK with real receipts; grow the product list from receipt names.

## Iteration 11 — exclude products after onboarding
- Exclusions from recipes/profile with immediate partial re-plan (`PlanNotifier.applyExclusions`), menu banner.
  Tests: Flutter 67, backend 92.

## Iteration 10 — products, brands, receipts
- Generic product list + my products (brand, fat %, package) + one search in PL/EN/RU (D-031); online brand search
  via the server (D-032); Carrefour receipt fixes. Tests: backend 92, Flutter 60.

## Iteration 9 — own stores, add-only sharing
- Stores typed by hand are planner stores (D-029, K-29); price sharing is add-only with flood limits (D-030).
- Zero-setup Android Auto Backup (D-028). Tests: backend 90, Flutter 51.

## Iteration 8 — shared prices, Google Drive, Windows server
- Price entry when adding products + opt-in sharing with the server (S13-01..07, D-025): `features/shared/price_entry.dart`,
  `backend/app/services/crowd.py`, `api/v1/observations.py`, migration `0003`. Verified end-to-end on the docker stack
  (two devices → published median price in `/catalog/prices`).
- Google Drive backup/sync (S13-08, D-026): `core/google_drive.dart`, `data/sync.dart`; needs the owner's Google Cloud
  setup + signing key (K-25).
- Windows server (S13-09, D-027): `scripts/windows/server.ps1`, `docs/WINDOWS_SERVER.md` (K-26).
- Next: owner sets up the server + Google Cloud (guide §5, §7); then S11-08 (on-device optimiser), S13-04 admin UI.

## Iteration 7 — receipt scanning
Receipts → "my prices" in one step (S6-02, D-024): on-device OCR (ML Kit), Polish receipt parser and abbreviation
matcher in `apps/mobile/lib/engine/receipt.dart`, review screen `features/shopping/receipt_screen.dart`. Not yet
tested on a phone with real receipts (K-24) — please try it on the APK from CI and send problem receipts (text).
Next: S11-08 (on-device optimiser).

## Iteration 6 — 1 000 recipes merged
The Codex branch `catalog/1000-recipes` is merged (1 103 recipes, 110 ingredients). Added labelled demo prices and
Open Prices category mappings for the 16 new ingredients, so all new recipes can be planned (previously 435 of them
were only plannable with pantry stock). Unverified recipes show a banner in the recipe screen. On-device planner on
the full catalog: ~1.2–1.8 s per 21-meal week (desktop JIT); 14–19 of 21 meals came from the new recipes.

## Iteration 5 — my prices
Users can record the price they actually paid (shopping list → tap the price). These prices rank above all other
sources (D-022) and make the next plans precise for their stores. Next: receipt OCR (S6-02) to capture a whole receipt at
once. The 1 000 Codex recipes are merged (iteration 6).

## Iteration 4 — open data
Daily sync of **real crowd-observed prices (Open Prices)** and **product data (Open Food Facts)** into dated
snapshots (`data/snapshots/`); 30 of the 94 previously priced ingredients have real, dated prices. The offline bundle retains this snapshot. GUS average
prices need a free API key (K-23). Details: DATA_SOURCES_RESEARCH.md §Field reconnaissance.

## Architecture change in iteration 3
The app is now **offline-first without an account** (D-017/D-018): bundled catalog + price snapshot, all user data
on the device, planner in Dart. Online is optional: "Update prices" and "More precise plan online" (stateless
`POST /api/v1/optimize`). See ARCHITECTURE.md §Offline-first.

## Current stage
Stages 0–2 and 4 are largely done; Stage 3 (catalog) has 1,103 localized recipes; Stage 5 has the provider architecture,
the promotion engine and manual import, but **no real store integration** (blocked on licensing, S0-04);
Stages 6–9 are partially started. The MVP user flow (spec §34, steps 1–12) works end-to-end with demo data.

- **Last completed task:** S6-02 receipt scanning (iteration 7; device test pending). Before that: S3-12 (merged in iteration 6) — added 1,000 recipes (300 breakfasts, 350 lunches and 350 dinners) to the seeds and offline bundle, with recipe pagination.
- **Next task:** S11-08 (improve the on-device optimiser — offline plans can be ~20 % pricier than the exact online plan),
  then S6-01 (barcode scanner, online), S9-02 (release signing). Licensed price source (S0-04) remains an owner decision.

## Done (verified)
| Area | State | Evidence |
|---|---|---|
| Data model | 45 tables, Alembic `0001`, `alembic check` clean, up/down tested | CI step, manual |
| Pricing engine | percent, fixed, 1+1/2+1/3+1, nth item, multi-buy, bundle, max/min qty, loyalty, coupon, day-of-week, region, basket threshold, no stacking | `tests/test_pricing.py` (22) |
| Optimizer | CP-SAT menu+basket, whole packages, pantry (+ per-item bonus in pantry mode), store limit, budget, modes, variety, two-phase solve warm-started by a greedy heuristic (verified fallback), explanations | `tests/test_optimizer.py` (13), API tests |
| Catalog | 1,103 recipes (PL/EN/RU), including 1,000 unverified additions and 750 lactose-free additions. 110 ingredients, all with (labelled demo) prices | `tests/test_seeds.py` (2) |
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

## Test results (2026-12-01, iteration 8)
- Backend: 88 passed (incl. 5 crowd/nearby tests); migration 0003 up/down + `alembic check` clean; ruff clean.
- Flutter: 48 passed (incl. pantry price entry, consent/outbox, Google Drive merge + two-phone sync); analyzer clean.
- Docker compose stack (Linux): build, migrations, seeds, two-device crowd price → published, worker jobs, backup.

## Test results (2026-11-30, iteration 7)
- Backend: 83 tests passed on PostgreSQL 16 (no backend changes in iteration 7). Ruff found no issues.
- Flutter: 42 tests passed (incl. 10 receipt parser/matcher tests and the receipt → my prices widget flow); analyzer clean;
  web build + Playwright: paste a receipt → review → 4 prices saved, no console errors.

## Test results (iteration 6)
- Backend: 83 passed; Flutter: 30 passed. The analyzer found no issues.
- The regenerated offline bundle preserved all existing recipe, ingredient, store and loyalty program IDs and retained the previous price snapshot.

## Earlier test results (2026-11-30)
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
