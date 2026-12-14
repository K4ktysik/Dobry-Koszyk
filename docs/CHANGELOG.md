# Changelog

## [0.14.0] — 2026-12-14 — Free receipts; Premium Family and tips
### Changed
- Receipt recognition in Telegram is free for everyone: no monthly quota and no receipt pack any more; only a daily
  anti-abuse limit (30 per person, `DK_TELEGRAM_RECEIPTS_PER_DAY`).
- Premium is now **Premium Family** (99 ⭐ / 30 days): shared shopping list and pantry for up to 6 people, spending
  report, deal alerts. Family members get Premium while the owner has it.
- Bot texts, `/premium`, privacy policy and terms updated; `/stats` shows families.
### Added
- Families: invite link `t.me/<bot>?start=fam_<code>` (shared from the app via Telegram's share sheet), join by the
  bot, owner removes members or ends the family, members leave. Shared documents sync through the server; in a
  family the app pulls every 30 s. Migration 0007 (`tg_families`, `tg_accounts.family_id`, `receipts_day`).
- Tips: «Support the project» 5 / 25 / 100 ⭐ (`/donate`, Premium screen); unlock nothing.
- Purchase history: every saved receipt is recorded (`purchases`, synced; deletion wins) → «Spending» screen:
  month total, shops, top products, receipts. Free in the Android app, Premium in Telegram.
### Fixed
- Telegram unreachable (network/proxy) made `/tg/invoice` and the family screen fail with 500; now a clear 503 /
  an invite code without the link.

## [0.13.0] — 2026-12-13 — Telegram stages 2–5: receipts, reminders, Stars, launch kit
### Added
- Receipts in Telegram: send a receipt photo to the bot (or scan in the Mini App) → OCR on the server (Tesseract,
  Polish) → the bot's button opens the receipt review screen in the Mini App. 5 free receipts per month; failed
  photos (under 3 lines) are not counted.
- Bot reminders: daily expiry reminder from the pantry (from 9:00, `/reminders` on/off); Premium: alerts about
  promotions for items on the shopping list, once per promotion, never from demo data unless explicitly enabled.
- Telegram Stars: Premium 30 days (auto-renewing subscription, 99 ⭐) and a 20-receipt pack (49 ⭐); payments
  checked on the server (payload, price), idempotent by charge id; `/premium`, `/paysupport`, `/terms` (+ `/terms`
  page); owner `/refund <charge_id>`. Premium screen in the Mini App profile.
- Launch kit: `/start <source>` attribution, owner `/stats` (users / payments / Stars per source, last payments),
  docs/LAUNCH.md (ad texts PL/RU, $10 plan, how to pick channels).
### Changed
- Receipt parser (full + Lite) tolerates Tesseract slips: `fszt`/`Iszts` → `1szt`, `+` as multiplier, glued `zł`,
  `Ą` as PTU letter, unreadable line total (qty × unit price), trailing junk. Real Carrefour photo: 7 of 9 lines
  (was 3).
- Privacy policy: receipt text and payment records.

## [0.12.0] — 2026-12-13 — Telegram bot + Mini App (stage 1)
### Added
- The full app runs as a Telegram Mini App: the web build is served by the server at `/app/`; inside Telegram the
  user's data is kept on our server per Telegram account (`/api/v1/tg/snapshot`, signed `initData`), restored
  before onboarding on a new device, pushed every 30 s when changed and when the app is hidden.
- Telegram bot (`python -m app.bot`, long polling): `/start` with the app button, menu button, `/privacy`, `/delete`
  (with confirmation). Picks up the quick-tunnel address automatically.
- Privacy policy page `/privacy` (PL/RU/EN); "Delete my data from the server" in the profile.
- Docker: the image builds the Flutter web app; `tunnel` (Cloudflare) and `bot` services (profile `telegram`);
  `server.ps1 telegram -Token …`. Guide: docs/TELEGRAM.md (BotFather, Windows, own domain, moving to a VPS).
### Fixed
- Onboarding language step showed Polish selected while the screen was in the phone's language (e.g. Russian).
- Lite: finishing shopping had no store preselected (save stayed disabled); FAB hero tag clash between tabs.

## [lite 1.0.0] — 2026-12-12 — Dobry Koszyk Lite (offline app, `apps/lite`)
### Added
- Separate, fully offline app: pantry (expiry dates, locations, minimum stock → shopping list, expiry reminders),
  receipt scanning (on-device OCR) → purchase history + pantry, prices you paid per store on the phone,
  shopping list with "≈ total per store" and "cheapest mix", finish shopping → purchase + pantry,
  spending per month (stores, categories, wasted food, budget), price history, loyalty cards with barcode,
  barcode scanner for products, own products (brand, variant, package) and own stores.
- Backup: file (share / clipboard), Android Auto Backup and optional Google Drive sync (`dobry-koszyk-lite-sync.json`
  in the app's hidden Drive folder). Internet is used only for Google sync.
- No server, no recipes, no estimated prices: every price shown is one the user paid.
- Same applicationId and signing key as the full app: installs over it and takes over its pantry, prices, products,
  stores and receipt names once.

## [0.11.1] — 2026-12-12 — backup file
### Added
- Profile → Backup: save a backup file (share sheet: Google Drive, Files, a chat…), copy to clipboard, restore from
  a file or from the clipboard (replaces this phone's data; id counters kept above restored ids). Lets users keep
  their data across reinstalls without any account.

## [0.11.0] — 2026-12-01 — exclude products after onboarding
### Added
- "Exclude from menus" next to every ingredient of a recipe, and Profile → "Excluded products" (search to add, chip
  to remove). Exclusions apply to the whole household and immediately re-plan only the meals that need the product;
  other meals stay, the shopping list is recomputed; "Allow again" in the confirmation.
- "Rebuild the menu with the new options" on the excluded-products screen (full re-optimisation).
- Menu banner when meals with excluded products remain (e.g. after editing the settings) with "Replace them".

## [0.10.1] — 2026-12-01 — real receipts
### Added
- Receipts from shops/places that are not a known chain: "Other shop / place…" with the name taken from the receipt
  header (e.g. "ASTANA Kebab", "Green Caffe Nero"); saved as an own store. It joins the planner stores only when
  the receipt has groceries (not only eating out).
- "Eating out" products (kebab/tortilla, coffee to go, meal, packaging/cup fee) and pet items (cat food, litter),
  more aliases (Sheba, Ptasie Mleczko, Heinz beans, luncheon meat).
### Fixed
- Receipt parser: "Sprzed. opod. PTU …", "PODSUMA", "Sp.zw.", "Podatek PTU", payment lines no longer risk being read
  as items; PTU letter before the name ("A Kubek"), numbered lines ("a. Średnia Tortilla.") cleaned.
- Abbreviation matching counts the letters that actually match ("HERB." → tea, not "herbatniki").
- Tests with the text of four real receipts (Carrefour Market/Express, a kebab place, Caffe Nero).

## [0.10.0] — 2026-12-01 — products, brands, receipts
### Added
- 190 generic grocery products beyond recipe ingredients (pelmeni, parówki, cola, sweets, drinks, household…),
  PL/EN/RU names + receipt abbreviations; 59 are linked to recipe ingredients (e.g. milk 3.2% → milk).
- "My products": create a product with brand, variant (fat %, light…), package and category, optionally used in
  recipes as an ingredient; from the receipt, the pantry or search. Synced via Google Drive; included in the export.
- One search over my products, the catalog and recipe ingredients in any language ("пельмени", "сосиски",
  "кока кола"); exact names first, own products first.
- "Search brands online": the server asks Open Food Facts (Poland) and pre-fills brand, size, fat % (cached, rate
  limited, ODbL attribution).
- Receipts: lines are matched to any product (not only ingredients); remembered per receipt name.
- Server accepts shared prices of generic and named products (migration 0004); only ingredient prices are aggregated
  into offers for the planner.
### Fixed
- Carrefour receipts: PTU group prefix ("C_", "A_") removed from names; OCR "iszt" read as "1szt".
- A shared price without a recipe ingredient would have been rejected by the server and blocked the send queue.

## [0.9.0] — 2026-12-01 — own stores, add-only price sharing
### Added
- Stores typed by hand (or picked on the map) become the user's own stores: added to "my stores", used by the
  planner with the prices paid there and, for everything else, the lowest known price from any source (marked as an
  estimate). Same store name → same store on every phone (synced via Google Drive).
### Changed
- Price sharing is add-only: there is no way to delete or change anything on the server through the app or the
  public API (moderation stays admin-only). The "delete my shared prices" button and endpoint are removed.
- Flood protection on POST /observations: 64 KB body cap read in a streaming way, 10 requests/min and 1000 items/day
  per IP (device-id rotation does not help), 300 items/day per install, DB work off the event loop; "stores near me"
  limited to 30 searches/hour per IP.
### Fixed (security)
- The global rate limiter keyed on any Authorization header, so random headers bypassed it; it now keys on the client
  IP. The API trusts X-Forwarded-For only from the Docker host side (real client IPs behind a tunnel).

## [0.8.1] — 2026-12-01
### Added
- Zero-setup backup: Android Auto Backup saves the app data to the phone's Google account and restores it on a new
  phone (secure storage excluded — its keys are device-bound). The Drive sync needs no setup by users either: the
  app folder and file are created on first sign-in; the Google OAuth client is a one-time setup of the app itself.

## [0.8.0] — 2026-12-01 — shared prices, Google Drive, Windows server
### Added
- "Add the price" when adding a product: price, store (list, typed by hand or "stores near me" from OpenStreetMap),
  discounted price + regular price, loyalty card. Known chains become your own prices for planning.
- Sharing prices with the server (asked once, opt-in, anonymous; offline queue; delete what you shared). The server
  publishes a store price to all users when ≥2 devices agree (median), with moderation for implausible prices.
- Backup & sync in your own Google Drive (hidden app folder): restore on a new phone, merge between phones.
- Windows server: `scripts/windows/server.ps1` (start/status/logs/update/admin/firewall) and docs/WINDOWS_SERVER.md
  (Docker Desktop, access from the internet, Google Cloud setup, signing key, backups).
- CI: release signing from secrets, Google client id from a repository variable, SHA-1 printed in the log.
### Fixed
- The daily open-data job was defined but never scheduled in the worker.
- The add-product sheet did not scroll (fields could fall off small screens).
- Database port of the compose stack bound to localhost only (configurable `DB_HOST_PORT`); LF line endings enforced
  for shell scripts so a Windows checkout still runs in Linux containers.

## [0.7.1] — 2026-12-01
### Fixed
- Receipt scanning crashed in the release APK ("NullPointerException … getClass() on a null object reference"):
  R8 full mode renamed ML Kit's reflection-discovered components. Keep rules for ML Kit, R8 full mode off, CI now
  fails if ML Kit registrars are renamed; R8 mapping uploaded as an artifact (`r8-mapping`) for readable stack traces.
- A native OCR failure now shows a plain message and opens the paste-text field instead of the raw exception.

## [0.7.0] — 2026-11-30 — receipt scanning
### Added
- Receipt scanning (shopping list → receipt icon, or Profile → "Scan a receipt"): photo or gallery, recognised on
  the phone with ML Kit (offline; the photo is never uploaded or stored); paste-text fallback on web.
- Polish receipt parser: store and date detection, quantities, weighed goods, "Rabat" lines, receipt-total check;
  abbreviated names matched to ingredients ("POMID.KROJ. 400G" → canned tomatoes); confirmed names are remembered.
- Review screen: product, package size and price per line are editable; saved lines become "my prices".
- Data export now includes my prices and remembered receipt names.
### Fixed
- Paid-price entry parsed money through a float; now integer grosze (`parsePlnInput`).

## [0.6.0] — 2026-11-30 — recipe expansion
### Added

- Added 1,000 localized recipes to the seed data and offline bundle, including 750 lactose-free dishes.
- Added mobile catalog pagination with the existing search, eligibility and favorites filters.
- Recipe screen shows a banner on recipes not yet reviewed by a culinary editor.
- Labelled demo prices and Open Prices category mappings for the 16 new ingredients; offline bundle rebuilt
  (recipe/ingredient/store IDs unchanged).

## [0.5.0] — 2026-11-30 — my prices
### Added
- "How much did you paid?": tap a price on the shopping list to record the price actually paid (store, promo flag).
  Own prices are the most trusted source (regular: 120 days, promotional: 7 days) and are used in the next plans.
- Source ranking per store+ingredient (app and backend): own price > official/licensed > crowd observations > demo.
- Menu shows the share of the basket confirmed in the last 14 days; profile lists "My prices" with a delete option.

## [0.4.0] — 2026-11-30 — open data
### Added
- Open Prices importer (real crowd-observed prices in Poland, dated, ODbL) with curated category/store map,
  processed-variant exclusions and price plausibility checks; past discounts never shown as current promotions.
- Open Food Facts enrichment of products with a barcode (allergens, traces, nutrition, ingredients) with polite
  rate limiting / 429 back-off.
- Daily sync (`python -m app.cli daily-sync`, worker 05:37) writing dated snapshots to `data/snapshots/YYYY-MM-DD/`.
- Real prices win over demo prices for the same store+ingredient (backend and app). The app bundle now ships
  52 observed prices; store status "observed prices"; observation date shown on shopping-list items; ODbL attribution.
- Migration 0002 (product enrichment columns).

## [0.3.0] — 2026-11-30 — offline-first
### Changed
- The app works fully offline without an account: bundled catalog + price snapshot, all user data on the device,
  meal planner running on the phone (Dart port of the pricing engine with 400-case parity tests, recipe filter,
  nutrition, heuristic optimiser, basket and shopping list).
### Added
- Online (optional): "Update prices" (`GET /api/v1/catalog/prices`, `/catalog/bundle`) and "More precise plan online"
  (`POST /api/v1/optimize`, stateless, nothing stored).
- `scripts/build_bundle.sh`; bundle drift test; golden pricing fixtures; E2E `scripts/e2e/online.js`.
- Android: INTERNET permission for release builds, runtime-configurable server address, cleartext HTTP for LAN testing.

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
