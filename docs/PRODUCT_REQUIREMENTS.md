# Product requirements (summary)

Source: the master prompt (owner's brief). This file condenses it; when in doubt the brief wins.

**Product:** a weekly meal & grocery planner for Poland (PLN; g/kg/ml/l/pcs) that minimises spending and food
waste while respecting budget, prices/promotions, household, diet, allergies (strict), dislikes, equipment,
time, pantry & expiry dates, stores and loyalty cards. Android first, iOS-ready, web demo. PL primary, RU, EN.

**Audience:** students, singles, couples, families, budget-conscious users, athletes, people with dietary
restrictions, busy people.

**MVP flow (§34):** open app → stores → diet → pantry → budget → menu → recipes → replace dishes → shopping list
→ recalculated cost → check bought items → add to fridge. Real logic, persistence, PL/RU/EN, Android, real DB,
verifiable math, demo data clearly labelled, price import, provider architecture.

**Hard rules:** no invented prices/promotions; allergens strict (unknown ⇒ unsafe); budget never auto-raised;
whole-package costing; no scraping/bypassing protections; LLM optional and never authoritative; RODO.

**Monetisation (later):** free vs premium via feature flags; no payments before a stable version; safety
features never paywalled.

Feature-by-feature status: [DEVELOPMENT_CHECKLIST.md](DEVELOPMENT_CHECKLIST.md).
