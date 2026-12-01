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

## Crowd prices and nearby stores (0.8.0)

| Method | Path | Auth | Purpose |
|---|---|---|---|
| POST | `/api/v1/observations` | none (anonymous install id) | `{device_id, items:[{ingredient_code? \| generic_code? \| product_name?, store_code? \| store_name?, store_osm_id?, package_milli, price_grosze, regular_price_grosze?, discounted, loyalty_card, observed_at, source}]}` → per item `accepted` / `review` (implausible, unknown chain) / `rejected` (reason). Max 100 items and 64 KB per call; per IP 10 calls/min and 1000 items/day; 300 items per device per day; plus the global limit. Sent by the app only with the user's consent. **Add-only:** there is no public endpoint to delete or change anything. |
| GET | `/api/v1/stores/nearby?lat&lon&radius_m` | none | Grocery stores from OpenStreetMap (30 searches per IP per hour); coordinates rounded to 2 decimals before querying Overpass, never stored; returns `store_code` for known chains and coordinates so the app sorts by exact distance locally. 503 when the map service is unreachable. |
| GET | `/api/v1/admin/observations?status=review` | admin | Moderation queue. |
| PATCH | `/api/v1/admin/observations/{id}` | admin | `{status: accepted \| rejected}` (audited). |
| POST | `/api/v1/admin/crowd/aggregate` | admin | Publish crowd prices now (the worker does it every `DK_CROWD_REFRESH_MINUTES`). |

Published crowd prices appear in `/api/v1/catalog/prices` as offers with `confidence: "user_observed"` (product name
"… (ceny użytkowników)"), dated with the newest observation.
| GET | `/api/v1/products/search?q=` | none | Brand search (Open Food Facts, Poland): `{items:[{code, name, brand, variant (fat % for dairy), unit, package_milli, category}]}`. Cached 24 h; ≤8 upstream searches/min server-wide; 60/hour per IP. |
