# Store integration guide

## Adding a provider
1. Implement `StoreDataProvider` (`backend/app/providers/base.py`): `status()` and `fetch_offers(today)`
   returning `NormalizedOffer` (+ `NormalizedPromotion`). Set `kind` (`provider`/`manual`/`demo`) and `confidence`.
2. Never touch the DB in the provider — `app/services/imports.py::run_provider_import` handles store lookup,
   ingredient matching (explicit code → confirmed; unit-aware name match → auto with confidence; else
   unmatched → moderation), product dedup (EAN, or name+brand+package), offer upsert, promotions replacement,
   price history, deactivation of offers missing from a full refresh, store `integration_status`, job stats.
3. Register in `app/providers/registry.py::scheduled_providers`. The worker refreshes every
   `DK_PROVIDER_REFRESH_MINUTES` with 3 retries and exponential backoff.
4. Raise `ProviderUnavailable` when data cannot be fetched legally/technically — never return guessed data.

Planner uses only active offers from selected stores whose product is `confirmed` or `auto` with confidence ≥ 80
and whose package unit equals the ingredient base unit.

## Open data (Open Prices / Open Food Facts)
`app/providers/open_prices.py` (kind `open_data`, confidence `user_observed`, store status `observed`) maps
observations via `data/seeds/open_data_map.json`: `categories` (ingredient → OFF category tags, most specific wins),
`stores` (chain → name fragments), `exclude` (ingredient → category tags / name fragments of processed variants).
Add a mapping there when a new ingredient is introduced; `backend/tests/test_open_data.py` uses a real-data fixture.
Run `python -m app.cli daily-sync` to import, enrich and write a snapshot; `scripts/build_bundle.sh` includes open data
by default (`WITH_OPEN_DATA=0` for demo-only).

## Manual import format
CSV (`;` or `,`, UTF-8) columns: `store, product_name, brand, ean, ingredient, package_quantity, package_unit
(g|kg|ml|l|pcs|szt), price_pln (comma or dot), region, valid_from, valid_to, source_url, promo_kind, promo_params
(JSON), promo_valid_from, promo_valid_to, promo_loyalty_program, promo_coupon (1/true/tak), promo_min_qty,
promo_max_qty, promo_days (0|1… Mon=0), promo_description`. Example: `data/imports/example_offers.csv`.

JSON: list (or `{"offers": [...]}`) of objects with the same fields and `promotions: [...]`.

| promo_kind | params (integers) |
|---|---|
| percent | `percent_bp` (2500 = 25 %) |
| fixed_price | `price_grosze` |
| buy_x_get_y | `buy`, `free` (1+1, 2+1, 3+1) |
| nth_item_discount | `n`, `percent_bp` (2nd item −50 %) |
| multi_buy | `min_units` + `unit_price_grosze` or `percent_bp` (all units when ≥ min) |
| bundle_price | `qty`, `price_grosze` (3 for 9,99) |

Loyalty codes: `moja_biedronka, lidl_plus, kaufland_card, moj_carrefour, moje_auchan, zappka`.
Invalid rows are reported per row and skipped; the job status becomes `partial`.
