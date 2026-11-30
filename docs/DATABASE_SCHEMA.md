# Database schema

PostgreSQL 16, SQLAlchemy 2 models in `backend/app/models/`, migrations in `backend/alembic/versions/`.
Money columns `*_grosze` are integers; quantities `Numeric(12,3)` in the ingredient base unit (g, ml, pcs).

```mermaid
erDiagram
  users ||--|| user_preferences : has
  users ||--o| budgets : has
  users ||--o| nutrition_goals : has
  users ||--o{ household_permissions : "role in"
  households ||--o{ household_permissions : grants
  households ||--o{ household_members : "eating profiles"
  household_members ||--o{ user_allergies : has
  household_members ||--o{ excluded_ingredients : has
  users ||--o{ user_stores : selects
  users ||--o{ user_loyalty_programs : holds
  users ||--o{ user_equipment : owns
  stores ||--o{ loyalty_programs : offers
  stores ||--o{ store_locations : has
  ingredients ||--o{ ingredient_aliases : "names PL/EN/RU"
  ingredients ||--o{ ingredient_allergens : has
  allergens ||--o{ ingredient_allergens : ""
  ingredients ||--o{ ingredient_substitutions : ""
  ingredients ||--o{ products : "matched to"
  products ||--o{ product_barcodes : has
  products ||--o{ product_offers : "sold as"
  stores ||--o{ product_offers : sells
  data_sources ||--o{ product_offers : provides
  data_sources ||--o{ import_jobs : runs
  product_offers ||--o{ promotions : has
  products ||--o{ price_history : observed
  recipes ||--o{ recipe_translations : ""
  recipes ||--o{ recipe_ingredients : ""
  recipes ||--o{ recipe_steps : ""
  recipes ||--o{ recipe_equipment : needs
  recipes ||--o{ recipe_category_links : ""
  recipe_categories ||--o{ recipe_category_links : ""
  ingredients ||--o{ recipe_ingredients : ""
  households ||--o{ meal_plans : has
  meal_plans ||--o{ meal_plan_items : ""
  recipes ||--o{ meal_plan_items : ""
  meal_plans ||--o| shopping_lists : generates
  shopping_lists ||--o{ shopping_list_items : ""
  households ||--o{ pantry_items : stores
  pantry_items ||--o{ pantry_transactions : "changes via"
  users ||--o{ favorite_recipes : ""
  users ||--o{ recipe_ratings : ""
  users ||--o{ audit_logs : ""
  users ||--o{ idempotency_keys : ""
```

## Notable design points
- **Ingredient ≠ product ≠ offer ≠ promotion.** Base ingredient (nutrition, allergens, diet flags) → concrete
  product (brand, package, EAN, `match_status` auto/confirmed/rejected/unmatched) → store offer (regular price,
  validity, region, source, `fetched_at`, `confidence` live/manual/user_observed/estimated/demo) → promotions.
- `household_members` are eating profiles (portion %, age group); `household_permissions` are account roles.
- `user_allergies` is keyed by member (table name kept from the spec).
- `meal_plan_items` carry `day` (no separate `meal_plan_days` table — one row per day×meal is enough).
- `pantry_items.quantity` is a cache of `pantry_transactions`; `quantity_known=false` = "some, unknown".
- Not yet created (planned with their features): `receipts`, `receipt_items`, `purchases`, `notifications`,
  `product_translations`, `promotion_conditions` (conditions live in `promotions` columns + `params`).

Indexes: FKs indexed; `product_offers(store_id, product_id)`, `price_history(product_id, store_id, observed_at)`,
`ingredient_aliases.normalized`, unique constraints on natural keys (codes, user×store, plan×day×meal, list×client_uuid).
