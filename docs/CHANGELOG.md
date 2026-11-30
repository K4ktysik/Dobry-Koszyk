# Changelog

## [0.2.0] — 2026-11-30
### Added
- 59 new own recipes (total 103): Polish classics (bigos, gołąbki, barszcz, kapuśniak, chłodnik, kopytka,
  leniwe, ryba po grecku…), soups, vegan/vegetarian mains, salads, desserts, more breakfasts.
- 15 new ingredients (cabbage, sauerkraut, beetroot, cauliflower, peas, green beans, kefir, ham, couscous,
  bulgur, cocoa, ginger, chili, pumpkin, semolina) with PL/EN/RU names and demo prices.
- Greedy heuristic used as CP-SAT hint and verified fallback (`solver.status = heuristic`).
- Pantry mode: fixed bonus per pantry ingredient used (doubled when expiring).
- Seed integrity tests (`tests/test_seeds.py`); loader reads all `data/seeds/recipes*.json`.
### Fixed
- Optimizer timeouts on full-week plans with the larger catalog.

## [0.1.0] — 2026-11-29
### Added
- Backend: data model (45 tables) + Alembic migration; pricing/promotion engine; recipe filter; CP-SAT
  planner (two-phase, modes, variety, batch cooking, pantry, store limits, budget, explanations); shopping
  lists with offline sync; pantry transactions with undo; promotions with eligibility; store comparison;
  family households with roles; RODO export/delete/consent; admin API; providers (demo, manual import,
  honest store stubs, Open Food Facts); scheduler worker; rate limiting; idempotency keys; audit log.
- Data: 12 stores, 6 loyalty programmes, 14 allergens, 15 appliances, 79 ingredients (PL/EN/RU synonyms),
  44 original recipes (PL/EN/RU), labelled DEMO product prices for Biedronka/Lidl/Kaufland.
- Mobile (Flutter): onboarding (15 steps), menu, recipe + cooking mode, recipes browser, shopping list,
  pantry, promotions, profile, design system, PL/EN/RU, light/dark, tablet navigation rail.
- Admin web panel; Docker/Compose; CI workflow; backups; docs.
