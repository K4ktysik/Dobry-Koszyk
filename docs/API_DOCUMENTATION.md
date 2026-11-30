# API

Base prefix `/api/v1`. Interactive OpenAPI: `/api/docs` (JSON: `/api/v1/openapi.json`).
Auth: `Authorization: Bearer <JWT>` (guest or registered). Language: `?lang=pl|en|ru` or `Accept-Language`.
Errors: `{"error": {"code": "...", "message": "...", "details": ...}}` (422 validation, 401, 403, 404, 409, 429).
Money: integer grosze. Idempotency: `Idempotency-Key` header on `POST /meal-plans/generate`; shopping-list
manual items/sync are idempotent via `client_uuid`. Rate limit: `DK_RATE_LIMIT_PER_MINUTE` per token/IP.

| Group | Endpoints |
|---|---|
| `/auth` | `POST /guest`, `POST /register`, `POST /login`, `POST /upgrade` |
| `/profiles` | `GET /me`, `PATCH /me/preferences`, `PUT /me/members`, `PUT /me/equipment`, `PUT /me/stores`, `PUT /me/loyalty`, `PUT /me/budget`, `PUT /me/nutrition`, `POST /me/nutrition/estimate`, `POST /me/consents`, `GET /me/export`, `DELETE /me` |
| reference | `GET /reference`, `GET /stores`, `GET /data-freshness` |
| offline app (public, no auth) | `GET /catalog/bundle` (recipes, ingredients, reference; quantities in milli-units), `GET /catalog/prices` (offer + promotion snapshot with provenance), `POST /optimize` (stateless exact plan: `{profile, pantry[{ingredient_code,quantity,unit,expires_on}], week_start, mode, locked{"day|meal": recipe_code}}` → `{assignment{"day|meal": recipe_code}, solver, gap_pct}`; nothing is stored) |
| `/ingredients` | `GET ?q=&category=&limit=&offset=`, `GET /{code}` |
| `/recipes` | `GET ?q=&category=&meal_type=&max_minutes=&eligible_only=&favorites_only=`, `GET /{id}?servings=`, `PUT/DELETE /{id}/favorite`, `PUT /{id}/rating` |
| `/meal-plans` | `POST /generate`, `GET /current?week_start=`, `GET ""` (history), `GET /{id}`, `GET /{id}/items/{item}/alternatives`, `POST /{id}/items/{item}/replace`, `PATCH /{id}/items/{item}` (portions), `POST /{id}/items/{item}/cooked` |
| `/shopping-lists` | `GET /current`, `GET /{id}`, `PATCH/DELETE /{id}/items/{item}`, `POST /{id}/items`, `POST /{id}/sync`, `POST /{id}/to-pantry`, `GET /{id}/export?group=store|category` |
| `/pantry` | `GET ?include_empty=`, `POST`, `PATCH /{id}`, `POST /{id}/transactions`, `GET /{id}/transactions`, `POST /transactions/{tx}/undo` |
| `/promotions` | `GET ?store=` (current, with `eligible` + `ineligible_reason`) |
| `/prices` | `GET /compare?plan_id=&travel_cost_pln_per_store=`, `GET /history?product_id=` |
| `/barcode` | `GET /{ean}` (local catalog → Open Food Facts; never a price source) |
| `/households` | `GET /current`, `POST /join`, `PATCH /{id}/permissions/{user}`, `POST /{id}/leave` |
| `/admin` | `POST /imports` (multipart CSV/JSON), `GET /imports`, `POST /offers`, `PATCH /offers/{id}`, `GET /providers`, `POST /providers/{code}/refresh`, `GET /products?match_status=`, `PATCH /products/{id}`, `GET /audit-logs`, `GET /stats` |

Planned groups not yet implemented: `/receipts`, `/statistics`, `/notifications`, `/nutrition` (separate), `/budgets` (covered by profiles).
Access control: every household resource checks the caller's role (`viewer` read, `editor` write, `owner` roles);
foreign resources return 404.
