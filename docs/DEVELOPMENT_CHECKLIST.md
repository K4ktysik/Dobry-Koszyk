# Development checklist

Generated from `scripts/checklist_source.py` — edit that file and re-run it.

**Total: 238 tasks** · BLOCKED: 7 · DONE: 164 · IN_PROGRESS: 4 · TESTING: 3 · TODO: 60

Statuses: TODO, IN_PROGRESS, BLOCKED, TESTING, DONE. Priorities: P0 (MVP-critical) … P3.


## Stage 0 — Research & design

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S0-01 | Check environment & tools | P0 | - | DONE | env | Tools listed in PROJECT_STATUS | - |
| S0-02 | Requirements analysis | P0 | - | DONE | docs | PRODUCT_REQUIREMENTS.md | - |
| S0-03 | Price data sources research (desk research) | P0 | - | DONE | docs | DATA_SOURCES_RESEARCH.md | - |
| S0-04 | Contact Blix / Moja Gazetka / DataMiners for licensing | P0 | S0-03 | BLOCKED | business | Written offer/terms received | - |
| S0-05 | Architecture choice | P0 | - | DONE | docs | ARCHITECTURE.md, DECISIONS.md | - |
| S0-06 | Database design + ER diagram | P0 | S0-05 | DONE | docs | DATABASE_SCHEMA.md | - |
| S0-07 | UI/UX & design system | P0 | - | DONE | docs | UI_UX_GUIDE.md, DESIGN_SYSTEM.md | - |
| S0-08 | Acceptance criteria | P0 | - | DONE | docs | PROJECT_PLAN.md §Definition of done | - |
| S0-09 | Legal review of store data usage & RODO | P0 | S0-03 | TODO | legal | Written legal opinion | - |

## Stage 1 — Foundation

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S1-01 | Monorepo layout | P0 | - | DONE | repo | Structure per README | - |
| S1-02 | FastAPI app skeleton, config via env | P0 | S1-01 | DONE | backend | /health ok | smoke |
| S1-03 | SQLAlchemy models (45 tables) | P0 | S0-06 | DONE | backend/models | metadata loads | pytest |
| S1-04 | Alembic initial migration | P0 | S1-03 | DONE | backend/alembic | upgrade/downgrade/check clean | CI step |
| S1-05 | Standardised API errors | P0 | S1-02 | DONE | backend/core | {error:{code,message,details}} | API tests |
| S1-06 | JWT auth + guest mode | P0 | S1-02 | DONE | backend/auth | guest/register/login/upgrade | API tests |
| S1-07 | Argon2 password hashing | P0 | S1-06 | DONE | backend/core | argon2-cffi | - |
| S1-08 | Rate limiting (memory/Redis) | P1 | S1-02 | DONE | backend/core | 429 over limit | manual |
| S1-09 | Idempotency-Key support | P1 | S1-02 | DONE | backend/api | replay same response | test_idempotent_generate |
| S1-10 | Docker image + compose (db, redis, api, worker, backup) | P0 | S1-04 | DONE | infrastructure | image builds & boots | manual docker run |
| S1-11 | GitHub Actions CI (backend + mobile + APK) | P0 | S1-10 | DONE | ci | green pipeline on GitHub | CI |
| S1-12 | Flutter project (android/ios/web) | P0 | S1-01 | DONE | mobile | flutter analyze clean | flutter test |
| S1-13 | Riverpod + GoRouter + Dio wiring | P0 | S1-12 | DONE | mobile | providers & routes | widget tests |
| S1-14 | ARB localisation PL/RU/EN (320 keys) | P0 | S1-12 | DONE | mobile/l10n | no hard-coded UI strings | locale test |
| S1-15 | Design tokens & theme (light/dark) | P0 | S0-07 | DONE | mobile/theme | palette applied | component tests |
| S1-16 | Migrate to material_ui/cupertino_ui packages | P1 | S1-12 | DONE | mobile | no deprecated imports | analyze |
| S1-17 | .env.example & secrets policy | P0 | - | DONE | repo | no secrets in git | - |
| S1-18 | Nightly DB backups with retention | P1 | S1-10 | DONE | scripts/backup.sh | dump + 14d retention | manual |
| S1-19 | Error monitoring (Sentry or self-hosted) | P1 | S1-02 | TODO | backend, mobile | errors visible in dashboard | - |
| S1-20 | Structured JSON logging + request ids | P2 | S1-02 | TODO | backend | log lines with request id | - |

## Stage 2 — Mobile UI

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S2-01 | Onboarding container (progress, back, resume) | P0 | S1-13 | DONE | mobile/onboarding | step saved server-side | app_test |
| S2-02 | Step 1 language & location | P0 | S2-01 | DONE | mobile | lang + city + postal saved | e2e |
| S2-03 | Step 2 stores (status per store) | P0 | S2-01 | DONE | mobile | no fake 'connected' state | e2e |
| S2-04 | Step 3 household members & portions | P0 | S2-01 | DONE | mobile | custom portion % | e2e |
| S2-05 | Step 4 meals | P0 | S2-01 | DONE | mobile | saved | e2e |
| S2-06 | Step 5 eat days vs cook days | P0 | S2-01 | DONE | mobile | saved | e2e |
| S2-07 | Step 6 kitchen equipment grid | P0 | S2-01 | DONE | mobile | saved | e2e |
| S2-08 | Step 7 diet (strict vs soft) | P0 | S2-01 | DONE | mobile | saved | e2e |
| S2-09 | Step 8 cooking style | P0 | S2-01 | DONE | mobile | saved | e2e |
| S2-10 | Step 9 calories/macros + adult estimate | P1 | S2-01 | DONE | mobile | estimate adults only | API test (estimate) |
| S2-11 | Step 10 allergies + consent dialog | P0 | S2-01 | DONE | mobile | consent required | test_multiple_allergies_strict |
| S2-12 | Step 11 dislikes + free text | P0 | S2-01 | DONE | mobile | saved | test_free_text_dislike |
| S2-13 | Step 12 pantry quick add | P0 | S2-01 | DONE | mobile | known/unknown qty | API tests |
| S2-14 | Step 13 loyalty (no passwords) | P0 | S2-01 | DONE | mobile | coupon flag saved | promotions test |
| S2-15 | Step 14 budget + mode + max stores | P0 | S2-01 | DONE | mobile | saved | e2e |
| S2-16 | Step 15 summary & generation (real stages) | P0 | S2-01 | DONE | mobile+backend | measured stage timings | test_generation_reports_all_real_stages |
| S2-17 | Bottom nav (5 tabs) + rail on tablets | P0 | S1-13 | DONE | mobile/shell | tabs work | e2e |
| S2-18 | Menu screen: budget, freshness, demo, days | P0 | S2-17 | DONE | mobile/plan | summary matches API | app_test |
| S2-19 | Replace dish (alternatives + auto) | P0 | S4-10 | DONE | mobile+backend | basket recalculated | test_replace_dish_recalculates |
| S2-20 | Change portions per meal | P0 | S4-10 | DONE | mobile+backend | recalculated | test_change_portions_recalculates |
| S2-21 | Mark cooked → pantry write-off (+undo) | P0 | S6-30 | DONE | mobile+backend | pantry decreases | test_cooked_consumes_pantry_and_undo |
| S2-22 | Recipe screen (nutrition, cost, allergens, steps) | P0 | S3-10 | DONE | mobile/recipe | scaling works | test_recipe_detail_scaling |
| S2-23 | Cooking mode (step screen, timers, wakelock) | P1 | S2-22 | DONE | mobile/recipe | manual check | manual |
| S2-24 | Recipe browser + favourites | P1 | S2-22 | DONE | mobile/recipe | search/filter | manual |
| S2-25 | Shopping list screen (store/category) | P0 | S5-20 | DONE | mobile/shopping | totals match | e2e |
| S2-26 | Offline outbox for shopping list | P0 | S2-25 | DONE | mobile+backend | ops replayed idempotently | test_offline_sync_idempotent |
| S2-27 | Checked items → pantry | P0 | S2-25 | DONE | mobile+backend | no duplicates | test_full_mvp_flow |
| S2-28 | Export/share list (text) | P1 | S2-25 | DONE | mobile+backend | clipboard text | manual |
| S2-29 | Pantry screen (fridge/freezer/cupboard) | P0 | S6-30 | DONE | mobile/pantry | transactions + undo | test_pantry_transactions_and_undo |
| S2-30 | Promotions screen with eligibility | P0 | S5-12 | DONE | mobile/promotions | reasons shown | test_promotions_loyalty_and_coupons |
| S2-31 | Profile: language, theme, notifications, RODO | P0 | S1-13 | DONE | mobile/profile | export/delete work | test_export_and_delete_account |
| S2-32 | Plan history view | P2 | S2-18 | DONE | mobile/plan | read-only past plans | manual |
| S2-33 | Store comparison sheet | P1 | S5-30 | DONE | mobile/shopping | incomplete never cheapest | test_store_comparison_never_ranks_incomplete |
| S2-34 | Own recipe photos/illustrations | P1 | S3-12 | TODO | content | licensed images per recipe | - |
| S2-35 | Typed Dart models (replace Map<String,dynamic>) | P2 | S1-13 | TODO | mobile | freezed/json models | unit tests |
| S2-36 | Drift offline DB if outbox grows | P3 | S2-26 | TODO | mobile | see DECISIONS D-007 | - |
| S2-37 | Accessibility pass (TalkBack/VoiceOver) | P1 | S2-18 | IN_PROGRESS | mobile | all actions labelled | manual + semantics tests |
| S2-38 | Tablet layouts for all screens | P2 | S2-17 | IN_PROGRESS | mobile | plan screen done; others TODO | golden tests |
| S2-39 | Golden tests for key screens | P2 | S2-18 | TODO | mobile/test | goldens in CI | flutter test |
| S2-40 | Ingredient substitution UI | P2 | S3-08 | TODO | mobile/recipe | shows substitutes | - |

## Stage 3 — Data catalog

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S3-01 | Stores catalog (12 chains) | P0 | S1-03 | DONE | data/seeds | reference.json | seed loads |
| S3-02 | Loyalty programmes | P0 | S3-01 | DONE | data/seeds | 6 programmes | - |
| S3-03 | EU-14 allergens | P0 | S1-03 | DONE | data/seeds | 14 allergens PL/EN/RU | - |
| S3-04 | Kitchen equipment + capabilities (hob) | P0 | S1-03 | DONE | data/seeds | provides mapping | test_no_oven |
| S3-05 | 110 base ingredients with synonyms PL/EN/RU | P0 | S1-03 | DONE | data/seeds | aliases searchable | API test |
| S3-06 | Ingredient nutrition (approx. reference values) | P0 | S3-05 | DONE | data/seeds | flagged unverified | - |
| S3-07 | Verify nutrition against official tables (IŻŻ/USDA) | P1 | S3-06 | TODO | data | nutrition_verified=true with source | - |
| S3-08 | Ingredient substitutions dataset | P2 | S3-05 | TODO | data | ≥50 substitutions | - |
| S3-09 | Polish name normalisation (diacritics) | P0 | S3-05 | DONE | backend/core/text | ą→a, ł→l | matcher tests |
| S3-10 | Own recipes (PL/EN/RU, steps, timers) | P0 | S3-05 | DONE | data/seeds | validated refs | seed loads |
| S3-11 | Extend to 100 recipes (first full version) | P0 | S3-10 | DONE | data/seeds | 100 reviewed recipes | seed validation |
| S3-12 | Add 1,000 localized recipes and paginate the offline catalog | P2 | S3-11 | DONE | data/seeds, mobile | 1,103 recipes available offline | seed and mobile tests |
| S3-20 | Culinary review of the expanded recipe catalog | P1 | S3-12 | TODO | content | reviewed recipes marked verified | - |
| S3-13 | Recipe categories | P0 | S3-10 | DONE | data/seeds | 16 categories | - |
| S3-14 | Verified alternative methods (oven→air fryer…) | P1 | S3-10 | DONE | data/seeds | used in planning | test_oven_alternative_air_fryer_used |
| S3-15 | Demo product catalog (labelled DEMO) | P0 | S3-05 | DONE | data/seeds | confidence=demo | tests |
| S3-16 | Products / barcodes / packages model | P0 | S1-03 | DONE | backend/models | product ≠ ingredient ≠ offer | - |
| S3-17 | Recipe admin CRUD API + panel | P1 | S7-01 | TODO | backend+admin | create/edit recipes | API tests |
| S3-18 | Product translations table | P3 | S3-16 | TODO | backend | - | - |
| S3-19 | Seed validation tests (run in CI) | P1 | S3-10 | DONE | backend/tests/test_seeds.py | fails on broken refs | test_seeds |

## Stage 4 — Menu planning

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S4-01 | Hard-constraint recipe filter with reasons | P0 | S3-10 | DONE | backend/services/recipe_filter | allergens/diet/equipment/time | API tests |
| S4-02 | Unknown allergen info ⇒ unsafe | P0 | S4-01 | DONE | backend | strict | unit (filter) |
| S4-03 | May-contain traces handling | P0 | S4-01 | DONE | backend | avoid_traces flag | API tests |
| S4-04 | Strict diets (vegan, vegetarian, …, keto carb cap) | P0 | S4-01 | DONE | backend | - | test_vegan_menu |
| S4-05 | Portions per member (no medical norm) | P0 | S1-03 | DONE | backend | portion_pct | test_family_portions |
| S4-06 | Nutrition computed from ingredients | P0 | S3-06 | DONE | backend/services/nutrition | per serving | recipe test |
| S4-07 | CP-SAT optimizer (menu + basket jointly) | P0 | S4-01 | DONE | backend/optimizer | feasible plans | test_optimizer |
| S4-08 | Whole-package cost (AddElement tables) | P0 | S4-07 | DONE | backend/optimizer | pay for packages | test_cheapest_whole_package_cost |
| S4-09 | Pantry usage ≤ known stock, expiring bonus | P0 | S4-07 | DONE | backend | - | test_pantry_* |
| S4-10 | Replace/lock meals and re-optimise | P0 | S4-07 | DONE | backend/services/planner | others unchanged | test_replace_dish_recalculates |
| S4-11 | Optimisation modes (7) | P0 | S4-07 | DONE | backend | weights per mode | test_single_store_mode |
| S4-12 | Budget hard constraint & explicit over-budget | P0 | S4-07 | DONE | backend | never auto-increase | test_over_budget_only_with_consent |
| S4-13 | Infeasibility explanations | P0 | S4-07 | DONE | backend | budget/slots/store limit | test_insufficient_budget_explained |
| S4-14 | Two-phase solve (cost phase + warm start) | P0 | S4-07 | DONE | backend | no timeouts on tight budgets | test_budget_levels |
| S4-15 | Variety: repeat cap + convex penalty | P1 | S4-07 | DONE | backend | ≤2 servings/week default | test_variety_penalty |
| S4-16 | Batch cooking (cook days, fridge/freeze) | P1 | S4-07 | DONE | backend | prep_day + notes | manual |
| S4-17 | Cost split: used / packages / leftovers / savings | P0 | S4-08 | DONE | backend | invariants hold | check_math in tests |
| S4-18 | Independent post-verification of constraints | P0 | S4-07 | DONE | backend | 500 on violation | - |
| S4-19 | Improve optimality gap (LNS / decomposition) | P1 | S4-07 | TODO | backend/optimizer | gap <5% in 10 s for 21 slots | benchmark |
| S4-20 | Per-member meal attendance (not everyone eats every meal) | P2 | S4-05 | TODO | backend+mobile | - | - |
| S4-21 | Per-member nutrition targets | P2 | S4-06 | TODO | backend | - | - |
| S4-22 | Leftover-aware weekly planning across weeks | P2 | S4-09 | TODO | backend | - | - |
| S4-23 | Async generation job + progress events | P2 | S4-07 | TODO | backend+mobile | real streamed progress | - |
| S4-25 | Greedy heuristic: CP-SAT hint + verified fallback | P0 | S4-14 | DONE | backend/optimizer | no timeouts with 100+ recipes | test_greedy_* |
| S4-26 | Pantry-mode per-item usage bonus | P1 | S4-09 | DONE | backend/optimizer | pantry mode uses stock | test_pantry_mode_item_bonus |
| S4-24 | Planner performance benchmark suite | P1 | S4-07 | TODO | backend/tests | timings tracked | pytest -m bench |

## Stage 5 — Stores & promotions

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S5-01 | Provider interface + registry | P0 | S1-03 | DONE | backend/providers | StoreDataProvider | - |
| S5-02 | DemoProvider (labelled) | P0 | S5-01 | DONE | backend/providers/demo | is_demo | tests |
| S5-03 | ManualImportProvider CSV/JSON | P0 | S5-01 | DONE | backend/providers/manual_import | validated rows | test_imports |
| S5-04 | Import pipeline: dedup, matching, history | P0 | S5-01 | DONE | backend/services/imports | price_history rows | test_imports |
| S5-05 | Unit-aware auto matching + moderation threshold | P0 | S5-04 | DONE | backend | ≥80 used | test_admin_import_and_moderation |
| S5-06 | Store providers report honest unavailability | P0 | S5-01 | DONE | backend/providers/stores | no fake data | test_unavailable_provider |
| S5-07 | Scheduler worker with retries/backoff | P0 | S5-01 | DONE | backend/workers | interval refresh | manual |
| S5-08 | Stale price flagging | P0 | S5-04 | DONE | backend | stale count in summary | - |
| S5-09 | Biedronka integration (licensed source) | P0 | S0-04 | BLOCKED | backend/providers | real offers | - |
| S5-10 | Lidl integration (licensed source) | P0 | S0-04 | BLOCKED | backend/providers | real offers | - |
| S5-11 | Kaufland integration (licensed source) | P0 | S0-04 | BLOCKED | backend/providers | real offers | - |
| S5-12 | Promotion engine (percent, fixed, X+Y, nth, multi, bundle) | P0 | - | DONE | backend/services/pricing | exact grosze | test_pricing |
| S5-13 | Loyalty/coupon/day/region/limits eligibility | P0 | S5-12 | DONE | backend | - | test_pricing |
| S5-14 | No stacking; best single promo | P0 | S5-12 | DONE | backend | - | test_promotions_not_stacked |
| S5-15 | Basket-threshold promotions (2nd pass) | P1 | S5-12 | DONE | backend | - | test_basket_threshold_promotion |
| S5-16 | Region mapping postal code → voivodeship | P1 | S5-13 | TODO | backend | regional promos usable | - |
| S5-17 | Promotions API with eligibility reasons | P0 | S5-12 | DONE | backend/api | - | test_promotions_loyalty_and_coupons |
| S5-18 | Price history API | P2 | S5-04 | DONE | backend/api/prices | - | - |
| S5-19 | Open Food Facts barcode lookup | P1 | S5-01 | DONE | backend/providers/open_food_facts | UA + rate limit doc | manual |
| S5-20 | Shopping list generation from plan | P0 | S4-17 | DONE | backend/services/shopping | keeps manual/checked | API tests |
| S5-30 | Store comparison (complete baskets, 2-store split) | P1 | S5-20 | DONE | backend/api/prices | - | test_store_comparison |
| S5-31 | Travel cost per store in comparison | P2 | S5-30 | DONE | backend | query param | - |
| S5-32 | Store locations dataset | P3 | S3-01 | TODO | data | - | - |
| S5-33 | Provider monitoring alerts | P2 | S5-07 | TODO | backend | alert on repeated failures | - |

## Stage 6 — Extended features

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S6-01 | Barcode scanning in app (mobile_scanner) | P1 | S5-19 | TODO | mobile | EAN-13/8/UPC | device test |
| S6-02 | Receipt OCR (on-device ML Kit) + confirmation UI → my prices | P1 | S11-01 | TESTING | mobile | user confirms every line; photo never leaves the phone | receipt_test, app_test, web E2E (paste); device test pending |
| S6-03 | Receipts & receipt_items tables + API (optional: only if users opt in to sharing prices) | P2 | S1-03 | TODO | backend | price observations | - |
| S6-04 | Polish receipt abbreviation matcher (on device; learns confirmed names) | P1 | S6-02 | DONE | mobile/engine/receipt.dart | POMID.KROJ. → canned tomatoes | receipt_test |
| S6-05 | Purchases history | P1 | S6-03 | TODO | backend | - | - |
| S6-10 | Family: invite code, join, roles | P0 | S1-06 | DONE | backend/api/households | viewer read-only | test_family_roles |
| S6-11 | Family: realtime sync (WebSocket/polling) | P2 | S6-10 | TODO | backend+mobile | - | - |
| S6-12 | Family: suggest a dish | P3 | S6-10 | TODO | backend+mobile | - | - |
| S6-20 | Statistics API (planned vs actual spend) | P1 | S6-05 | TODO | backend | - | - |
| S6-21 | Statistics screen | P1 | S6-20 | TODO | mobile | - | - |
| S6-25 | Notifications: local (expiry, cooking, shopping) | P1 | S2-31 | TODO | mobile | quiet hours respected | - |
| S6-26 | Notifications: push (FCM/APNs) | P2 | S6-25 | TODO | backend+mobile | - | - |
| S6-30 | Pantry transactions (add/consume/adjust/discard/undo) | P0 | S1-03 | DONE | backend/services/pantry | no blind overwrites | test_pantry_transactions_and_undo |
| S6-31 | Expiry tracking + expiring-soon flags | P0 | S6-30 | DONE | backend+mobile | - | - |
| S6-32 | Recipes from pantry ('what can I cook') | P2 | S6-30 | TODO | backend | - | - |
| S6-40 | Favourites & ratings | P1 | S3-10 | DONE | backend+mobile | - | manual |
| S6-50 | LLM provider abstraction (OpenAI/Anthropic/Google/local) | P2 | - | TODO | backend/services/llm | structured validation | - |
| S6-51 | LLM: receipt abbreviation help (no health data) | P3 | S6-50 | TODO | backend | - | - |
| S6-52 | LLM: plan explanation | P3 | S6-50 | TODO | backend | - | - |

## Stage 7 — Admin panel

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S7-01 | Admin web panel (login, providers, import, moderation, audit) | P0 | S5-03 | DONE | apps/admin | works in browser | e2e admin |
| S7-02 | Admin CLI create-admin | P0 | S1-06 | DONE | backend/app/cli.py | - | manual |
| S7-03 | Audit log for sensitive changes | P0 | S1-03 | DONE | backend | admin + consent + roles | test_admin_import_and_moderation |
| S7-04 | Admin: users management | P2 | S7-01 | TODO | backend+admin | - | - |
| S7-05 | Admin: manual offer edit UI | P1 | S7-01 | TODO | admin | API exists | - |
| S7-06 | Admin: ingredients/allergens editing | P1 | S7-01 | TODO | backend+admin | - | - |
| S7-07 | Admin: localisation management | P3 | S7-01 | TODO | admin | - | - |
| S7-08 | Admin 2FA / SSO | P1 | S7-01 | TODO | backend | - | - |

## Stage 8 — Testing

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S8-01 | Pricing unit tests (22) | P0 | S5-12 | DONE | backend/tests | pass | pytest |
| S8-02 | Optimizer unit tests (10) | P0 | S4-07 | DONE | backend/tests | pass | pytest |
| S8-03 | API scenario tests (spec §35) | P0 | S4-07 | DONE | backend/tests | pass | pytest |
| S8-04 | Import/admin tests | P0 | S5-03 | DONE | backend/tests | pass | pytest |
| S8-05 | Flutter widget/unit tests (13) | P0 | S2-18 | DONE | mobile/test | pass | flutter test |
| S8-06 | Browser E2E of MVP flow (Playwright, web build) | P0 | S2-18 | DONE | scripts/e2e | 24 screens | node scripts/e2e/flow.js |
| S8-07 | Android device/emulator test | P0 | S1-11 | BLOCKED | mobile | needs Android SDK (blocked in dev container) | - |
| S8-08 | iOS build test | P1 | S1-12 | BLOCKED | mobile | needs macOS + Xcode | - |
| S8-09 | Security tests (authz, injection, rate limit) | P1 | S1-06 | IN_PROGRESS | backend | foreign-data tests done | test_access_to_foreign_data_denied |
| S8-10 | Load/performance tests | P2 | S4-24 | TODO | backend | - | - |
| S8-11 | Mobile integration_test on device | P1 | S8-07 | TODO | mobile | - | - |

## Stage 1 — Foundation

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S11-01 | Catalog + price bundle export (public endpoints, clean-DB build script) | P0 | S3-10 | DONE | backend/services/bundle, scripts/build_bundle.sh | assets regenerated | test_mobile_bundle_matches_seeds |
| S11-02 | Dart pricing engine, parity with Python (400 golden cases) | P0 | S5-12 | DONE | mobile/lib/engine/pricing.dart | bit-exact | engine_parity_test |
| S11-03 | Dart recipe filter + nutrition + text normalisation | P0 | S4-01 | DONE | mobile/lib/engine | same rules as backend | engine_planner_test |
| S11-04 | On-device heuristic planner (greedy + local search, store subsets) | P0 | S11-02 | DONE | mobile/lib/engine/planner.dart | full week < 2 s | engine_planner_test |
| S11-05 | Local data layer (profile, plan, list, pantry tx, favourites, history) | P0 | S11-04 | DONE | mobile/lib/data | works with server stopped | app_test + E2E flow.js |
| S11-06 | Online price update | P0 | S11-01 | DONE | mobile+backend | snapshot replaced, dated | E2E online.js |
| S11-07 | Hybrid exact online plan (stateless /optimize) | P1 | S11-04 | DONE | backend/api/v1/optimize.py, mobile | nothing stored; phone re-verifies | test_offline_support, E2E online.js |
| S11-08 | Improve on-device optimiser quality (swap/ruin-recreate, multi-start) | P1 | S11-04 | TODO | mobile/lib/engine | within 5 % of exact online on benchmark | benchmark test |
| S11-09 | Bundle size/versioning + incremental price updates | P2 | S11-06 | TODO | mobile+backend | ETag/version | - |
| S11-10 | Optional encrypted backup / export-import of local data | P2 | S11-05 | TODO | mobile | - | - |
| S11-11 | Optional family sync on top of local data | P3 | S11-05 | TODO | mobile+backend | - | - |
| S12-01 | Open Prices importer (PL, dated, ODbL attribution) | P0 | S5-01 | DONE | backend/providers/open_prices.py | real prices imported | test_open_data |
| S12-02 | Curated category/store map + exclusions + plausibility checks | P0 | S12-01 | DONE | data/seeds/open_data_map.json | no processed variants | test_processed_variants_... |
| S12-03 | Open Food Facts enrichment with 429 back-off | P1 | S12-01 | DONE | backend/services/off_enrichment.py | allergens/nutrition stored | test_off_parse_and_enrichment |
| S12-04 | Daily sync + dated snapshot files + worker job | P0 | S12-01 | DONE | backend/services/snapshot.py, workers | data/snapshots/DATE | test_snapshot_files |
| S12-05 | GUS average retail prices as labelled fallback | P2 | S12-04 | BLOCKED | backend/providers | needs free BDL API key | - |
| S12-06 | Moderation UI for observed products / mappings | P2 | S12-02 | TODO | apps/admin | - | - |
| S12-08 | Record actually paid price on the shopping list (my_price source) | P0 | S12-07 | DONE | mobile shopping, providers | used in next plan | engine_planner_test my paid prices |
| S12-09 | Source ranking my_price > official > crowd > demo (app + backend) | P0 | S12-07 | DONE | pricing.dart, planner.py | - | test_source_ranking_per_store |
| S12-10 | Basket freshness indicator (confirmed ≤14 days) | P1 | S12-08 | DONE | mobile plan | - | - |
| S12-11 | Share own prices to Open Prices (opt-in) | P2 | S12-08 | TODO | mobile+backend | needs OFF account/token | - |
| S13-01 | Crowd price observations API (consent, anonymous device hash, plausibility, review queue) | P0 | S12-08 | DONE | backend/api/v1/observations.py, services/crowd.py | accepted/review/rejected | test_crowd |
| S13-02 | Aggregate crowd prices into user_observed offers (≥2 devices, median, worker every 30 min) | P0 | S13-01 | DONE | services/crowd.py, workers | published to all users via /catalog/prices | test_crowd + docker E2E |
| S13-03 | Admin moderation of crowd prices (API) | P1 | S13-01 | DONE | api/v1/admin.py | accept/reject + audit | test_crowd |
| S13-04 | Admin panel UI for crowd moderation | P2 | S13-03 | TODO | apps/admin | - | - |
| S13-05 | Stores near me (OSM Overpass via server, coords rounded ~1 km, cached) | P1 | S13-01 | DONE | services/nearby.py, price_entry.dart | exact distance computed on the phone | test_crowd (fake Overpass) |
| S13-06 | Price fields when adding a product (store list/typed/nearby, discount, regular price, loyalty card) | P0 | S12-08 | DONE | features/shared/price_entry.dart | my price for chains; shared if consented | app_test |
| S13-07 | Sharing consent + offline outbox + withdraw/delete | P0 | S13-01 | DONE | providers.dart, profile | nothing sent without consent | app_test |
| S13-08 | Google Drive backup & sync (appDataFolder, merge rules, restore on new phone) | P1 | S11-01 | TESTING | core/google_drive.dart, data/sync.dart | merge unit tests + two-phone fake Drive | sync_test; real Google pending owner setup |
| S13-09 | Windows server: PowerShell script + guide (Docker Desktop, tunnel options, Google Cloud setup) | P0 | S9-01 | TESTING | scripts/windows/server.ps1, docs/WINDOWS_SERVER.md | compose stack verified in Linux; script not run on Windows | docker E2E |
| S13-10 | Own stores used by the planner (typed/map stores; lowest known price estimates) | P0 | S13-06 | DONE | local_services.dart withUserData, providers.dart | same id from the name on every phone | engine_planner_test, sync_test |
| S13-11 | Add-only crowd API + flood protection (IP/device/body limits; IP-keyed global limiter) | P0 | S13-01 | DONE | api/v1/observations.py, core/ratelimit.py | no public delete/update | test_crowd |
| S13-12 | Generic grocery products list (190, PL/EN/RU, receipt abbreviations, ingredient links) | P0 | S3-05 | DONE | scripts/generic_products_source.py | searchable offline | products_test |
| S13-13 | My products with brand/variant/package/category + editor; unified search | P0 | S13-12 | DONE | engine/products.dart, product_picker.dart | own products first | products_test, app_test |
| S13-14 | Online brand search via server (Open Food Facts, cached, rate-limited) | P1 | S13-13 | DONE | services/off_search.py, online_products.dart | pre-fills editor | test_crowd, app_test |
| S13-15 | Publish crowd typical prices for generic products | P2 | S13-12 | TODO | backend | - | - |
| S13-16 | Exclude products after onboarding (recipe action, profile screen) with immediate partial re-plan | P0 | S4-07 | DONE | exclusions.dart, excluded_screen.dart, PlanNotifier.applyExclusions | unaffected meals stay | exclusions_test, app_test |
| S14-01 | Lite app: pantry, receipts, own prices, list totals, spending, cards, scanner, reminders | P0 | - | DONE | apps/lite | works offline; prices only from own purchases | logic_test, app_test |
| S14-02 | Lite app: backup file, Auto Backup, Google Drive sync, migration from the full app | P0 | S14-01 | DONE | apps/lite/lib/data | data survives reinstall | logic_test, app_test |
| S14-03 | Lite APK in CI (same signing key/applicationId) | P0 | S14-01 | DONE | .github/workflows/ci.yml | artifact android-apk-lite | CI |
| S14-04 | Lite: test with real receipts on a phone | P1 | S14-03 | TODO | apps/lite | owner confirms | manual |
| S15-01 | Telegram auth (initData) + per-user data on the server + delete my data | P0 | - | DONE | api/v1/telegram.py, services/telegram.py | signature checked, per-user, RODO delete | test_telegram |
| S15-02 | Telegram bot: /start with Mini App button, menu button, /privacy, /delete | P0 | S15-01 | DONE | app/bot | long polling, tunnel address auto | test_telegram |
| S15-03 | Mini App: web build served at /app/, server sync, restore before onboarding | P0 | S15-01 | DONE | core/telegram, main.dart | verified in Chromium with signed initData | telegram_test, manual E2E |
| S15-04 | Docker: web build + tunnel + bot; server.ps1 telegram; guide incl. VPS move | P0 | S15-02 | DONE | Dockerfile, compose, docs/TELEGRAM.md | CI docker job green | CI |
| S15-05 | Owner creates the bot and starts it at home | P0 | S15-04 | TODO | owner | bot answers /start | manual |
| S15-06 | Receipts via the bot: photo -> server OCR -> review in the Mini App | P1 | S15-03 | DONE | services/ocr.py, bot, receipt_screen | real photo E2E; quota | test_telegram, receipt_test |
| S15-07 | Bot reminders: expiry, price alerts | P1 | S15-02 | DONE | services/reminders.py, bot | once a day; alerts Premium only, no demo | test_telegram |
| S15-08 | Telegram Stars: subscription + one-off purchases, server-side checks | P1 | S15-02 | DONE | services/premium.py, premium_screen.dart | idempotent, refunds; live payment not tested | test_telegram, telegram_test |
| S15-09 | Launch kit: /start sources, owner /stats, ad texts (docs/LAUNCH.md) | P1 | S15-08 | DONE | bot, docs/LAUNCH.md | - | test_owner_stats_by_ad_source |
| S15-10 | Owner: test purchase + family invite + /refund with the live bot, then first paid post | P1 | S15-11 | TODO | owner | payment arrives, family list shared, /stats shows the source | manual |
| S15-11 | Free receipts; Premium Family (shared list + pantry), tips, spending report | P1 | S15-08 | DONE | services/family.py, premium.py, spending_screen.dart | family E2E in Chromium (21 s) | test_telegram, spending_test, telegram_test |
| S12-07 | Real prices preferred over demo (backend + app) | P0 | S12-01 | DONE | planner.py, pricing.dart | - | test_real_price_beats_demo_for_same_store |

## Stage 9 — Release preparation

| ID | Task | Prio | Deps | Status | Components | Done when | Tests |
|---|---|---|---|---|---|---|---|
| S9-01 | App icon & splash | P1 | S1-12 | TODO | mobile | - | - |
| S9-02 | Android release signing config (key.properties from CI secrets) | P0 | S8-07 | IN_PROGRESS | mobile/android, ci | key outside git; owner must create the keystore + secrets (WINDOWS_SERVER.md §7.1) | - |
| S9-03 | APK + AAB release builds | P0 | S9-02 | TODO | ci | artifacts | CI |
| S9-04 | iOS build preparation | P1 | S8-08 | TODO | mobile/ios | - | - |
| S9-05 | Store screenshots & descriptions PL/EN | P2 | S9-03 | TODO | marketing | - | - |
| S9-06 | Privacy policy draft for legal review | P0 | S0-09 | TODO | docs/legal | - | - |
| S9-07 | Production deployment (managed Postgres, TLS) | P0 | S1-10 | TODO | infrastructure | DEPLOYMENT_GUIDE | - |
| S9-08 | Feature flags (free/premium) without payments | P2 | - | TODO | backend | flags table/env | - |
