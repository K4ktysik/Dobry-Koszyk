# Project plan

| Stage | Scope | Status |
|---|---|---|
| 0 Research & design | env check, requirements, data sources, architecture, DB, UI | done (licensing contacts pending) |
| 1 Foundation | repo, FastAPI, Postgres, migrations, Docker, CI, l10n, design system | done (CI not yet run on GitHub, monitoring TODO) |
| 2 Mobile UI | onboarding, menu, nav, profile, recipes, shopping, pantry | done for MVP |
| 3 Data catalog | ingredients, recipes, stores, allergens, nutrition, demo data, import | MVP dataset (44/100 recipes) |
| 4 Planning | filtering, portions, nutrition, packages, budget, optimisation, replace, pantry | done; optimality gap work pending |
| 5 Stores & promotions | providers, imports, real integrations, history, complex promos, comparison | engine done; real integrations blocked |
| 6 Extended | barcode, receipts, family, stats, notifications, favourites, AI | family/favourites done; rest TODO |
| 7 Admin | data management, moderation, import, monitoring | MVP panel done |
| 8 Testing | unit, integration, widget, E2E, security, performance, devices | partly done; devices blocked |
| 9 Release | icon, splash, signing, APK/AAB, iOS, store assets, privacy policy | TODO |

## Definition of done (app-level, spec §38)
Works on a mobile device · all buttons act · onboarding persists · menu from user parameters · allergens strict ·
correct budget · package costs · promotions per conditions · pantry correct · replace recalculates · list persists
· items → fridge · prices dated · demo/stale flagged · tests cover main scenarios · server starts by instructions
· DB via migrations · Android build · limitations documented.
Currently unmet: verified Android device build (K-04).
