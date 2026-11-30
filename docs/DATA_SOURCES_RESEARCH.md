# Price & product data sources — research

Status: desk research on 2026-11-29 (web search + official docs). **Not legal advice**; legal review is task S0-09.
Rule: no scraping, no bypassing logins/CAPTCHA/technical protection; only permitted sources.

| Source | Public API | Auth / cost | Commercial use | Regular prices | Promotions | Notes / status |
|---|---|---|---|---|---|---|
| <a id="biedronka"></a>Biedronka (biedronka.pl, Moja Biedronka app) | None found | — | Not granted | No | Leaflets on website/app only | Needs partnership. `BiedronkaProvider` reports unavailable. |
| <a id="lidl"></a>Lidl (lidl.pl, Lidl Plus) | None found | — | Not granted | No | Leaflets/app | Needs partnership. |
| <a id="kaufland"></a>Kaufland (kaufland.pl) | None found | — | Not granted | Partially on site | Leaflets | Needs partnership. |
| Aldi, Auchan, Carrefour, Netto, Dino, Stokrotka, Żabka, Intermarché, E.Leclerc | None found | — | Not granted | Varies (some e-shops) | Leaflets | Same approach; e-shop terms typically forbid automated extraction. |
| Blix (blix.pl, Grupa Blix / Qpony.pl Sp. z o.o.) | No public API documentation found | Contact kontakt@grupablix.pl | Only by agreement | No | Leaflet aggregator | Best candidate for a licensed promotions feed — **contact required** (S0-04). |
| Moja Gazetka (mojagazetka.com) | No public API / partner terms found | Unknown | Only by agreement | No | Leaflet aggregator | Contact required. |
| DataMiners (dataminers.pl) | No public product page/API found in search; a similarly named firm offers managed data-extraction services | Paid (bespoke) | Depends on their data rights — must be verified | Possibly | Possibly | Verify legality of their collection before buying (S0-09). |
| Open Food Facts | **Yes** — REST v2, documented | No key; descriptive `User-Agent: AppName/Version (contact)` required; rate limit 100 req/min for product reads (503 when exceeded) | Open data (ODbL; images CC BY-SA); attribution + share-alike for derived databases | No prices | No | Integrated for barcode lookup (`app/providers/open_food_facts.py`). Crowd-sourced allergen tags are treated as unreliable. |
| Receipts scanned by users | n/a | — | Own users' data with consent | Observations per store/date | No (never treated as current promo) | Planned (S6-02..05). |
| Manual import (admin CSV/JSON) | n/a | — | Uploader must hold rights | Yes | Yes | **Implemented**; confidence `manual`. |

## Recommendation
1. Short term: demo dataset (labelled) + manual import of prices the team is allowed to use.
2. Contact Blix and Moja Gazetka for a licensed promotions feed; ask the three priority chains (Biedronka,
   Lidl, Kaufland) about partner programmes.
3. Build crowdsourced price observations from receipts (with consent) as an independent, legal source.
4. Keep Open Food Facts for product metadata only.

Sources: [OFF API docs](https://openfoodfacts.github.io/openfoodfacts-server/api),
[OFF API conditions](https://support.openfoodfacts.org/help/en-gb/12-api-data-reuse/94-are-there-conditions-to-use-the-api),
[OFF ODbL](https://wiki.openfoodfacts.org/ODBL_License),
[Blix App Store listing](https://apps.apple.com/pl/app/blix-gazetki-promocyjne/id1012288672?l=pl),
[DataMiners (Clutch)](https://clutch.co/profile/dataminers).

## Field reconnaissance — 2026-11-30 (live API checks)

**Open Prices (prices.openfoodfacts.org)** — integrated (`app/providers/open_prices.py`).
- Filter that works: `location__osm_address_country_code=PL` → **2 407 observations in Poland** (of ~352 k worldwide);
  925 in the last 90 days, 1 184 in 180 days, 1 803 in 365 days (as of 2026-11-30). 98 % in PLN, 283 marked discounted.
- Chains present: Carrefour (Market), Lidl, Żabka, Biedronka, Kaufland, Dino, Lewiatan, Stokrotka, Rossmann…
- Coverage of our 94 base ingredients (curated category map `data/seeds/open_data_map.json`): 33 (90 d), 40 (180 d),
  47 (365 d) before quality filters; after exclusions (processed variants) and plausibility checks: **30 ingredients,
  52 store×product prices** in a 180-day window.
- Quality issues found and handled: processed variants tagged with the base category (breaded chicken as
  `en:chicken-breasts`, chili paste as `en:chili-peppers`, frankfurters as sausages, protein bread) → per-ingredient
  exclusions + price plausibility (0.33×–3× of a reference unit price). Past discounts are never treated as current.
- Licence ODbL 1.0 → attribution in the app and in every snapshot manifest; share-alike for derived databases
  (legal review S0-09).

**Open Food Facts product API** — integrated (`app/services/off_enrichment.py`).
- Rate limiting is real: ~85 req/min triggered HTTP 429; the importer now waits ~2 s per request, honours
  Retry-After and leaves failed products for the next run. Fresh produce often has no nutrition (expected).
- Allergen tags are crowd-sourced → stored for information, never used to declare a product safe.

**GUS — Bank Danych Lokalnych API** (bdl.stat.gov.pl) — **not integrated yet (blocked on an API key)**.
- Subject `P2917` "Ceny detaliczne wybranych towarów i usług konsumpcyjnych (dane miesięczne)" exists.
- The anonymous limit (1 000 requests / 12 h) is shared per IP and was already exhausted from the cloud
  environment; a free registered key (X-ClientId) is needed before variables can be mapped. Use: national/regional
  monthly average prices as an "estimated" fallback, clearly labelled.

**Not used:** store websites/apps and leaflet aggregators (no licence; ToS and database rights).
