# Instructions for AI coding agents (Codex and others)

Read in this order before changing anything: `docs/PROJECT_STATUS.md` → `docs/DEVELOPMENT_CHECKLIST.md`
→ `docs/ARCHITECTURE.md` → the module you will touch. `CLAUDE.md` contains the same rules.

## Non-negotiable product rules
1. **Never invent prices or promotions.** Real prices come only from a permitted source (licensed feed,
   manual import, receipt observation). Demo data must stay `confidence="demo"` and be shown with a DEMO badge.
2. **Allergens are an absolute constraint.** Unknown allergen info ⇒ unsafe. Never relax allergen or strict
   diet constraints to fit a budget. Always remind users to check packaging.
3. **Money is integer grosze** (or `Decimal` for quantities). No floats in money math — display only.
4. **Whole packages** are what users pay for; leftovers become pantry stock.
5. **The LLM is optional** and never the source of prices, promotions, allergen safety or the optimisation.
   Never send health/allergy data to third-party AI services.
6. Do not bypass authentication, CAPTCHA or technical protections of any website. No scraping without a licence.
7. Pantry quantities change only through transactions (add/consume/adjust/discard/undo).
8. All user-facing mobile strings live in ARB files (`scripts/l10n_source.py` generates them).

## Engineering rules
- Explore the existing code first; do not rewrite working modules for style; no duplicate functionality.
- No stubs pretending to work. If something can't be done, make it fail honestly and document it.
- After changing a module, run its tests. Do not claim something works without running it.
- Backend: `cd backend && .venv/bin/ruff check app tests && .venv/bin/pytest` (needs Postgres; see TESTING_GUIDE).
- Mobile: `cd apps/mobile && dart format -l 120 lib test && flutter analyze && flutter test` — always analyze AFTER formatting (CI fails on any analyzer info). Use `package:material_ui/material_ui.dart`
  (not the deprecated `package:flutter/material.dart`); use `appLocalizationDelegates` from `app.dart`.
- New DB columns ⇒ new Alembic migration (`alembic revision --autogenerate`), then `alembic check` must pass.
- Keep `docs/PROJECT_STATUS.md`, `docs/DEVELOPMENT_CHECKLIST.md` (via `scripts/checklist_source.py`),
  `docs/CHANGELOG.md`, `docs/KNOWN_ISSUES.md` and `docs/DECISIONS.md` up to date after each iteration.
- No secrets in git; configuration via `DK_*` env vars (`.env.example`).
- Ask the owner before: paid services, publishing apps, irreversible data operations, major architecture changes.

## Iteration report format
Done · Changed files · Tests run (with results) · Bugs found/fixed · Limitations · Next task (checklist ID).
