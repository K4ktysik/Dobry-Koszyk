# Architecture decision log

| ID | Date | Decision | Why / alternatives |
|---|---|---|---|
| D-001 | 2026-11-29 | Monorepo: `backend/`, `apps/mobile`, `apps/admin`, `data/`, `docs/` | One place for agents; shared seeds. |
| D-002 | 2026-11-29 | Money as integer grosze; quantities `Numeric`/`Decimal` | Exact, verifiable math. Floats only for display. |
| D-003 | 2026-11-29 | OR-Tools **CP-SAT** solves menu and basket **jointly** | Package sharing between recipes and promo thresholds make separate steps sub-optimal. Alternative: MILP (CBC/HiGHS) — CP-SAT handles `AddElement` cost tables natively. |
| D-004 | 2026-11-29 | Promotion cost via precomputed **cost table per offer** (`cost_table[n]`) + `AddElement`; linear cost when no promo | Exact for every promo type (1+1, nth item, bundles, limits) with one pricing implementation. |
| D-005 | 2026-11-29 | Two-phase solve: cost-only phase, then full objective warm-started | Single-phase search timed out on tight budgets; phase 1 also gives evidence for "budget too low". |
| D-006 | 2026-11-29 | Demo prices attached to real store entries, every price flagged `confidence=demo`, DEMO badge everywhere, store `integration_status=demo` | Product owner needs a realistic demo; honesty kept via labelling. Alternative (fictional stores) rejected for usability. |
| D-007 | 2026-11-29 | (superseded by D-017 for user data) Mobile offline cache: SharedPreferences JSON + operation outbox instead of Drift | Small data volume (one plan, one list, pantry); works on web without WASM setup; no codegen. Revisit (S2-36) if offline editing grows. |
| D-008 | 2026-11-29 | Use `material_ui` / `cupertino_ui` packages | `package:flutter/material.dart` is deprecated since Flutter 3.47. |
| D-009 | 2026-11-29 | Guest accounts are real server accounts (no e-mail) | Planning runs server-side; upgrade keeps data. |
| D-010 | 2026-11-29 | Allergen info unknown ⇒ ingredient unsafe for allergic users; "may contain" excluded by default (`avoid_traces`) | Spec: never claim safety without data. |
| D-011 | 2026-11-29 | Generation is synchronous; UI shows "in progress" then the server-measured stage list | Spec forbids simulating progress; async job with streamed events is S4-23. |
| D-012 | 2026-11-29 | No store scraping; store providers fail honestly until a licensed source exists | Legal risk; spec §12. |
| D-013 | 2026-11-29 | Weekly budget conversion: day×days, week, two_weeks/2, month×7/30 (floor) | Transparent; documented in MEAL_OPTIMIZER. |
| D-014 | 2026-11-29 | Repeat cap 2 servings/recipe/week (3 with batch cooking), auto-raised if too few candidates | Without it the cost objective repeated cheap dishes 6×. |
| D-015 | 2026-11-30 | Greedy constructive solution as CP-SAT hint and fallback (only if it satisfies all hard constraints) | With 100+ recipes single-worker CP-SAT found no feasible plan within the time budget. |
| D-016 | 2026-11-30 | Recipes may be split across `data/seeds/recipes*.json` | Keeps files reviewable as the catalog grows. |
| D-017 | 2026-11-30 | **Offline-first app, no account**: catalog + price snapshot bundled; all user data on the device; planner runs on the phone | Owner requirement: the app must work anywhere without internet; prices are refreshed online. |
| D-018 | 2026-11-30 | On-device optimiser is a deterministic heuristic (greedy + first-improvement local search, exact package/promo costs, optimal store subset); optional exact CP-SAT online ("hybrid") | OR-Tools is not available on mobile/web; owner chose the hybrid. The phone re-verifies constraints and recomputes money for any server plan. |
| D-019 | 2026-11-30 | Integer milli-units for quantities and grosze for money in Dart; Python generates golden pricing fixtures | Bit-exact parity between the two engines without a Decimal dependency. |
| D-020 | 2026-11-30 | Device ↔ server exchange uses stable codes (recipe/ingredient/store codes), never DB ids | Bundles may come from a different server database. |
| D-021 | 2026-11-30 | `/optimize` applies the request to a transient user in a transaction that is always rolled back | Exact solver reuse without storing any personal/health data. |
| D-022 | 2026-11-30 | Source ranking per store+ingredient: my_price (3) > live/manual (2) > user_observed (1) > demo (0); own promo prices valid 7 days, regular 120 days | Make prices precise for the user's own stores without licences; never let stale promos look current. |
| D-023 | 2026-11-30 | Append unverified recipe drafts after existing recipes in the offline bundle | Preserves the recipe and ingredient IDs referenced by installed apps. Existing ingredient and price sources are reused where available. |
| D-024 | 2026-11-30 | Receipt OCR on the device only (Google ML Kit text recognition, bundled Latin model; free, offline); the photo is neither uploaded nor stored; parsing/matching in pure Dart; every line confirmed by the user; result stored as `my_price` (source `receipt`, observed at the receipt date). Paste-text fallback on web/desktop | Privacy (no receipts on servers), works without internet, no paid OCR services; OCR errors are caught by the review screen and the receipt-total check |
