# Daily open-data snapshots

Written by `python -m app.cli daily-sync` (and the worker every day at 05:37 Europe/Warsaw).

    YYYY-MM-DD/prices.json    offers snapshot served to the app (demo + observed prices, each with provenance and date)
    YYYY-MM-DD/products.json  Open Food Facts enrichment: allergens/traces, nutrition per 100 g, ingredient list
    YYYY-MM-DD/manifest.json  counts, coverage, licences, skip statistics

Licence: observed prices and product data © Open Food Facts contributors (Open Prices / Open Food Facts), ODbL 1.0.
Demo prices are illustrative and NOT real store prices. Crowd allergen data is not reliable — always check the packaging.
