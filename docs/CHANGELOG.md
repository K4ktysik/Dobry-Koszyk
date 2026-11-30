# Changelog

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
