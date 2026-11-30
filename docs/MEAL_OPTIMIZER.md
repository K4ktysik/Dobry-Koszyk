# Meal optimizer

Code: `backend/app/services/planner.py` (orchestration), `backend/app/optimizer/model.py` (CP-SAT),
`backend/app/services/pricing.py` (money), `backend/app/services/recipe_filter.py` (hard constraints).
The LLM is never used to build the menu.

## Pipeline
1. **Context** — household members (sum of `portion_pct` = portions cooked per meal), allergies (union over
   members, `avoid_traces`), exclusions (ingredient ids + free-text keywords), strict diet, equipment
   capabilities (appliance → `provides`, e.g. any stove ⇒ `hob`), time cap (min of style caps / max minutes),
   selected stores **with data**, loyalty programs & coupon activation, budget, pantry, nutrition goal.
2. **Filter** (hard): allergens (`contains`; `may_contain` if avoid_traces; unknown allergen info ⇒ unsafe),
   strict diet flags, excluded ingredients/keywords, spicy, equipment (or verified alternative method),
   time, keto/low-carb carb caps per serving. Optional ingredients violating a constraint are dropped.
   Recipes needing an ingredient that is neither purchasable nor in the pantry are removed (`no_price`).
3. **Slots** — `plan_days × meal_types`. On non-cooking days the recipe must keep in the fridge for the gap
   since the last cooking day (or be freezable → note "freeze"); `prep_day` is stored.
4. **Optimise** — two phases (D-005): cost-only, then full objective warm-started (falls back to phase 1).
5. **Recompute money** with the pricing engine (single source of truth) + basket-threshold promotions pass.
6. **Verify** independently that every meal passes the filter and the budget holds (else HTTP 500).
7. **Persist** plan, items and shopping list (manual items and checked state preserved).

## Model
Quantities are scaled ×100 (0.01 g/ml/pcs). `need[i] = Σ x[s,r]·ceil(qty·portions/(100·servings)·100)`.

| Variable | Meaning |
|---|---|
| `x[s,r]` ∈{0,1} | recipe r in slot s; exactly one per slot (locked slots fixed) |
| `n[o]` ∈ 0..Nmax | packages of offer o |
| `cost[o]` | `AddElement(n[o], cost_table_o)` — exact promo price for n packages; linear if no promo |
| `p[i]` | pantry used, ≤ known non-expired stock, ≤ need |
| `y[store]` | store visited (`n[o] ≤ Nmax·y`) |

Constraints: coverage `Σ n·pkg + p ≥ need`; `Σ y ≤ max_stores`; `Σ cost ≤ budget` unless the user enabled
over-budget; servings per recipe ≤ repeat cap (2, or 3 with batch cooking; raised if too few candidates).

Objective (grosze×1000): basket cost + variety (convex: 2nd serving `variety_gr`, 3rd+ ×3) + same-day duplicate
penalty + time (`minute_gr`) − preference rewards (styles 1.5 zł/tag, favourite 2.5 zł, high-protein…)
+ |daily kcal − target| and protein shortfall + leftover value × waste factor − pantry value × pantry factor
(× expiring factor if expiring ≤3 days) + store visits.

| Mode | Emphasis |
|---|---|
| cheapest | low variety/nutrition weights |
| balanced | nutrition deviation 3 gr/kcal, protein 8 gr/g |
| variety | 30 zł per repeat |
| min_time | 40 gr per minute |
| pantry | pantry ×3, expiring ×6 |
| single_store | max 1 store |
| multi_store | cheap store visits |

## Costs reported (summary)
- `basket_total_grosze` — what you pay for whole packages (after eligible promotions).
- `used_ingredients_cost_grosze` — share of package cost actually used by the menu.
- `leftover_value_grosze` = basket − used (stays in the pantry).
- `promo_savings_grosze` (+ `_confirmed` for non-demo sources); never mixed with unspent budget.
- `budget_remaining_grosze` = plan budget − basket. Budget conversion: day×days, week, 2 weeks/2, month×7/30.
- `price_coverage_pct` — share of basket value from confirmed sources (live/manual/user_observed).
Invariants tested in `tests/test_api_scenarios.py::check_math`.

## Nutrition targets
Daily target × Σ meal shares (breakfast 25, 2nd breakfast 10, lunch 35, afternoon 10, dinner 25, snack 5, capped
100 %) per standard portion. Adult estimate: Mifflin–St Jeor × activity (adults only; never applied to children).

## Failure explanations
`no_recipes_for_slot` (with exclusion reason counts), `budget_too_low` (min cost from phase 1, whether proven),
`store_limit`, `ingredients_unavailable`, `no_price_data`, `optimizer_timeout`. Allergens never relaxed.
