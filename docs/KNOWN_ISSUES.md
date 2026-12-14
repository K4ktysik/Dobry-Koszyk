# Known issues and limitations

| # | Issue | Impact | Plan |
|---|---|---|---|
| K-01 | No licensed real-time price source for any chain | Plans use DEMO or manually imported prices | S0-04, S5-09..11 |
| K-02 | Optimality not proven on full-week plans: with 103 recipes the reported bound gap is 50–75 % after 10 s (`summary.solver.gap_pct`). The bound is weak (LP relaxation of the meal assignment); actual plans are valid and varied (≈16 distinct dishes / 21 meals). If the solver finds nothing in time, a verified greedy plan is used (`solver.status = heuristic`). | Plans may not be the cheapest possible | S4-19 (LNS/decomposition, tighter bounds) |
| K-03 | Generation takes up to `DK_OPTIMIZER_TIME_LIMIT_SECONDS` (default 10 s), synchronous | Waiting screen | S4-23 async jobs |
| K-04 | Release APK builds in GitHub Actions (artifact `android-apk`, unsigned debug-key release build, API URL defaults to `http://192.168.1.10:8000` and can be changed in the app), but it has not been tested on a device; iOS not built | Unverified on devices; a phone needs `API_BASE_URL` pointing at a reachable server | S8-07/08, S9-02 |
| K-05 | Nutrition values are approximate generic reference values (`nutrition_verified=false`) | Shown with "~" and "approximate" | S3-07 |
| K-06 | The 1,000 new recipes (`source=ai_draft`) are not yet reviewed by a culinary editor; the 16 ingredients they introduced have demo prices only (no Open Prices observations yet) | The app shows an "unverified recipe" banner on these recipes; amounts/times may need adjusting | S3-20 |
| K-07 | Regional promotions are never applied (no verified postal-code → region mapping) | Conservative: possible missed savings | S5-16 |
| K-08 | Every household member is assumed to eat every planned meal | Portions may be over-estimated | S4-20 |
| K-09 | Basket-threshold promotions are evaluated after optimisation (not optimised for) | Possible missed savings | documented |
| K-10 | Shopping list sync is last-write-wins per item; no realtime push for family members | Pull-to-refresh needed | S6-11 |
| K-11 | Recipe images are generated placeholders (no photo assets yet) | Visual only | S2-34 |
| K-12 | Notification toggles are stored but no notifications are sent yet | — | S6-25 |
| K-13 | Rate limiter is per-process unless `DK_REDIS_URL` is set | Multi-worker deployments | set Redis |
| K-14 | Mobile uses untyped JSON maps for API data | Refactoring risk | S2-35 |
| K-15 | Barcode endpoint exists; camera scanner UI not yet | — | S6-01 |
| K-16 | Android manifest allows cleartext HTTP (`usesCleartextTraffic`) for testing against a LAN server | Must be removed and HTTPS used before a store release | S9-02 |
| K-17 | On-device heuristic plans can be noticeably more expensive than the exact online solver (one E2E run: phone 116,45 zł vs server 90,53 zł for a week, not a like-for-like comparison) | Offline plans may cost more | S11-08 (better local search: swap/ruin-recreate moves, multi-start) |
| K-18 | All user data is stored in SharedPreferences JSON (no encryption at rest beyond the OS sandbox, no backup/sync) | Data lost if the app is uninstalled; no multi-device | S11-10 optional encrypted backup / sync |
| K-19 | Family sharing is not available in offline mode (server-side households remain but the app no longer uses accounts) | — | S11-11 |
| K-20 | Price snapshot bundled in the app ages; demo promotions in the bundle expire and are then (correctly) not applied | Cheaper plans need "Update prices" | ship bundle updates with app releases |
| K-21 | Observed (Open Prices) coverage is partial: 30 of 94 ingredients, 52 prices, up to 180 days old; the rest uses DEMO prices | Mixed real/demo baskets; demo labelled | grow via receipts (S6-02), GUS fallback (S12-05) |
| K-22 | Category-based matching of crowd data can still mis-assign products despite exclusions and plausibility checks | Occasional wrong price for an ingredient | moderation UI for observed products (S12-06) |
| K-23 | GUS average prices not integrated (needs a free BDL API key) | — | S12-05 |
| K-24 | Receipt OCR: the 0.7.0 APK crashed on scanning (R8, fixed in 0.7.1 — awaiting confirmation on the phone); not yet tested with real receipts (parser tested on synthetic receipts in Biedronka/Lidl print layouts; browser test of the paste path). iOS needs deployment target ≥ 15.5 for ML Kit (iOS not built yet). APK grows by the bundled Latin OCR model (several MB) | Unusual receipt layouts may be parsed partially — the total check warns, the user can fix lines | S6-02 device test |
| K-25 | Google Drive sync not tested with a real Google account: needs the owner's Google Cloud project, OAuth clients and a stable signing key (docs/WINDOWS_SERVER.md §7). Until then the profile shows "available in a configured build" | No cloud backup yet; local export still works | S13-08 |
| K-26 | `scripts/windows/server.ps1` was not executed on Windows (no Windows here); the same compose stack was verified in a Linux container | First run on Windows may need a fix | S13-09 |
| K-27 | Crowd prices need ≥2 devices per store+ingredient before anyone benefits; for a single tester set DK_CROWD_MIN_DEVICES=1 temporarily | Slow start with few users | — |
| K-28 | "Stores near me" depends on the public Overpass API (rate limits) and on the server having internet | Falls back to the store list | cache is 7 days per ~1 km cell |
| K-29 | Own stores get the lowest known price for every ingredient they were not priced at (owner's choice): the planner may prefer an own store for items whose real price there is higher | Plans with own stores can look cheaper than reality until real prices are entered there; those items are marked as estimates | enter prices from that store (receipt, pantry) |
| K-30 | Per-IP limits treat users behind one NAT/carrier IP as one client (1000 shared prices/day per IP) | Heavy sharing from one network may be throttled | raise DK_CROWD_IP_ITEMS_PER_DAY |
| K-31 | Prices of generic/own products not linked to an ingredient are stored and shared, but not yet published back to users (only ingredient prices are aggregated) | No crowd "typical price" for e.g. cola yet | aggregate generic products (S13-12) |
| K-32 | The generic product list (190) is hand-made; OFF brand search needs internet + server | Rare products need "Create product" | grow the list from receipts |
| K-33 | Lite and full app share one applicationId: only one can be installed; going back from lite to the full app needs uninstall (lower versionCode) and loses lite data unless backed up | Cannot run both side by side | backup file / Google Drive before switching |
| K-34 | Lite receipt matching uses the bundled product list (308) + names learned from earlier receipts; new receipts need a few manual picks | First receipts take longer to review | learned names are reused |
| K-35 | Lite expiry dates are defaults per product/category (e.g. frozen +90 days), not read from packaging | Dates may need a tap to correct | "Change expiry" on the item |
| K-36 | Quick tunnel address changes on every restart; `/start` buttons in old messages stop working (menu button is updated) | Users may need to press `/start` again | own domain + named tunnel, or VPS (docs/TELEGRAM.md) |
| K-37 | Server OCR (Tesseract) is less accurate than ML Kit on photos: e.g. 7 of 9 lines on a real Carrefour photo, some totals unreadable | User must check lines before saving | better preprocessing; optional paid OCR only with owner's consent |
| K-38 | Sync is whole-document with per-document "newer wins"; two devices editing the same document within 30 s keep the later one | Rare lost edit | finer merge if needed |
| K-39 | Privacy policy is a template; the owner must set DK_PRIVACY_CONTROLLER and review it | Required before public launch | — |
| K-40 | Bot handles updates one by one; while a receipt is recognised (2–6 s) other messages wait | Slower replies at peak | worker thread / queue if users grow |
| K-41 | Deal alerts need real promotions in the server database; without them Premium gives only unlimited receipts | Premium value depends on data | import promotions (store integrations) |
| K-42 | Stars → money: Telegram's withdrawal rules/delays apply; refunds only by the owner via `/refund` | — | — |
| K-43 | Daily messages are checked every 10 min in one process; no retry queue if Telegram is down at that moment | A reminder can be skipped that day | — |
| K-44 | Family list/pantry are whole documents ("newer wins"): two people editing within the same ~30 s keep the later change | Rare lost tick/item in a family | per-item merge of shopping/pantry |
| K-45 | Spending report includes only receipts saved from version 0.14 on; the Premium check for it is in the app (data is the user's own anyway) | Earlier receipts are not in the report | — |
| K-46 | Invite link needs the bot's username (getMe); if Telegram is unreachable the app copies `fam_<code>` instead, to send as `/start fam_<code>` | Rare | — |
