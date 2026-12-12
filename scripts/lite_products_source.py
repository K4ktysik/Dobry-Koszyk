"""Product list of the lite app: generic grocery products + the base products (former recipe ingredients) with their
own shelf life and storage. Writes apps/lite/assets/catalog/products.json.
Run after scripts/generic_products_source.py:  python scripts/lite_products_source.py
"""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CATEGORY = {
    "grains": "cereals",
    "oils": "condiments",
    "sauces": "condiments",
    "spreads": "condiments",
    "dairy_alt": "dairy",
    "protein_plant": "dairy",
    "nuts": "snacks",
}


def main() -> None:
    generic = json.loads((ROOT / "data/seeds/generic_products.json").read_text(encoding="utf-8"))["items"]
    packages = {}
    with (ROOT / "data/seeds/demo_products.csv").open(encoding="utf-8") as f:
        for r in csv.DictReader(line for line in f if not line.startswith("#")):
            packages[r["ingredient"]] = float(r["package_qty"])
    base = []
    for r in csv.DictReader((ROOT / "data/seeds/ingredients.csv").open(encoding="utf-8")):
        aliases = [a.split(":", 1)[1] for a in r["aliases"].split(";") if ":" in a]
        pkg = packages.get(r["code"])
        base.append(
            {
                "code": r["code"],
                "category": CATEGORY.get(r["category"], r["category"]),
                "unit": r["unit"],
                "package": int(pkg) if pkg and pkg >= 1 else None,
                "names": {"pl": r["pl"], "en": r["en"], "ru": r["ru"]},
                "aliases": aliases,
                "shelf_days": int(r["shelf_days"]) if r["shelf_days"] else None,
                "storage": r["storage"] or None,
            }
        )
    items = [{**g, "ingredient": None} for g in generic] + base
    doc = {"format": 1, "note": "Generic + base products (no prices). Source: scripts/lite_products_source.py", "items": items}
    out = ROOT / "apps/lite/assets/catalog/products.json"
    out.write_text(json.dumps(doc, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    print(f"{len(items)} products ({len(base)} base)")


if __name__ == "__main__":
    main()
