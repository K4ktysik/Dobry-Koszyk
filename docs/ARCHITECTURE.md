# Architecture

```mermaid
flowchart LR
  subgraph Client
    M[Flutter app<br/>Android · iOS · web] -->|REST JSON + JWT| API
    A[Admin SPA /admin] --> API
  end
  subgraph Backend
    API[FastAPI /api/v1] --> S[Services]
    S --> P[Pricing engine]
    S --> F[Recipe filter]
    S --> O[CP-SAT optimizer]
    S --> DB[(PostgreSQL)]
    W[Worker / scheduler] --> PR[Providers]
    PR --> I[Import pipeline] --> DB
    API -.optional.-> R[(Redis: rate limit)]
  end
  PR --> D1[DemoProvider]
  PR --> D2[ManualImport CSV/JSON]
  PR --> D3[Store providers<br/>unavailable until licensed]
  API --> OFF[Open Food Facts<br/>barcode lookup]
```

## Layers
- **API (`app/api/v1`)** — validation (Pydantic), auth, permission checks, serialisation. No business logic.
- **Services (`app/services`)** — business logic:
  - `pricing.py` pure functions: package × promotion → grosze. Shared by optimizer, shopping list, estimates.
  - `recipe_filter.py` hard constraints with reasons (allergens, diet, equipment, time, exclusions).
  - `planner.py` builds context from DB, slots, runs the optimizer, explains failures, computes the basket, persists.
  - `shopping.py`, `pantry.py` (transactions), `imports.py` (normalise, match, dedup, history), `accounts.py`.
- **Optimizer (`app/optimizer/model.py`)** — DB-free CP-SAT model ([MEAL_OPTIMIZER.md](MEAL_OPTIMIZER.md)).
- **Providers (`app/providers`)** — one module per data source, returning normalised records; never touch the DB.
- **Models (`app/models`)** — SQLAlchemy 2 typed models; migrations in `backend/alembic`.
- **Workers** — APScheduler process refreshing providers with retries/backoff.

## Mobile
`lib/core` (config, API client, storage, money), `lib/data/providers.dart` (Riverpod notifiers: session,
plan, shopping (offline outbox), pantry…), `lib/design` (design system), `lib/features/*` (screens),
`lib/router.dart` (GoRouter, onboarding redirect, StatefulShellRoute with 5 tabs). The server is the source of
truth; the app caches the last plan/list/pantry/profile in SharedPreferences and queues shopping-list edits
offline (idempotent `client_uuid` + `/sync`). Token in `flutter_secure_storage`.

## Key flows
1. **Guest start**: app → `POST /auth/guest` → token → `GET /profiles/me` → onboarding.
2. **Generate**: `POST /meal-plans/generate` → planner: context → filter → slots → two-phase CP-SAT →
   pricing recompute → post-verification → persist plan + shopping list → response with real stage timings.
3. **Replace dish**: other meals locked, target slot excluded/fixed → full re-optimisation of the basket.
4. **Import prices**: admin uploads CSV/JSON → validation → ManualImportProvider → import pipeline → offers
   (confidence `manual`) + promotions + price history; unmatched products wait for moderation.

## Cross-cutting
Errors: `{"error":{"code","message","details"}}`. Money: integer grosze. Time: `app/core/clock.py`
(freezable for tests), Europe/Warsaw. Config: `DK_*` env vars. Audit log for admin/consent/role changes.
