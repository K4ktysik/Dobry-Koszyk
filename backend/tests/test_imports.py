"""Manual import pipeline, provider status and admin moderation."""

import json

from sqlalchemy import select

from app.core.db import SessionLocal
from app.core.security import create_access_token
from app.models import ImportJob, Product, User
from app.providers.manual_import import parse_csv, parse_json
from app.providers.stores import BiedronkaProvider
from app.services.imports import run_provider_import

CSV = """store;product_name;brand;ean;ingredient;package_quantity;package_unit;price_pln;region;valid_from;valid_to;source_url;promo_kind;promo_params;promo_valid_from;promo_valid_to;promo_loyalty_program;promo_coupon;promo_min_qty;promo_max_qty;promo_days;promo_description
lidl;Ryż basmati 1 kg;Golden Sun;5900000000017;rice;1;kg;7,99;;;;https://example.org/leaflet;percent;{"percent_bp": 2000};2026-12-07;2026-12-13;;;;;;-20%
kaufland;Pomidory krojone 400 g;K-Classic;;;400;g;2,49;;;;;;;;;;;;;;
biedronka;Coś nieznanego;X;;;1;szt;3,00;;;;;;;;;;;;;;
lidl;Zły wiersz;X;;rice;abc;kg;1;;;;;;;;;;;;;;
"""


def admin_headers():
    with SessionLocal() as db:
        u = User(email="admin@example.org", is_guest=False, is_admin=True)
        db.add(u)
        db.commit()
        return {"Authorization": f"Bearer {create_access_token(u.id, is_admin=True)}"}


def test_parse_csv_reports_bad_rows():
    res = parse_csv(CSV.encode())
    assert len(res.offers) == 3 and len(res.errors) == 1 and res.errors[0]["row"] == 5


def test_parse_json_validates_promotions():
    data = [
        {
            "store": "lidl",
            "product_name": "Masło 200 g",
            "ingredient": "butter",
            "package_quantity": "200",
            "package_unit": "g",
            "price_pln": "6.49",
            "promotions": [
                {"kind": "buy_x_get_y", "params": {"buy": 1}, "valid_from": "2026-12-07", "valid_to": "2026-12-13"}
            ],
        }
    ]
    res = parse_json(json.dumps(data).encode())
    assert not res.offers and "missing params" in json.dumps(res.errors)


def test_admin_import_and_moderation(client):
    h = admin_headers()
    r = client.post("/api/v1/admin/imports", headers=h, files={"file": ("offers.csv", CSV.encode(), "text/csv")})
    assert r.status_code == 201, r.json()
    job = r.json()
    assert job["status"] == "partial" and job["stats"]["imported"] == 3 and job["stats"]["parse_errors"] == 1
    with SessionLocal() as db:
        p = db.scalar(select(Product).where(Product.name == "Pomidory krojone 400 g", Product.brand == "K-Classic"))
        assert p.match_status == "auto" and p.match_confidence >= 80  # auto-matched by name
        unknown = db.scalar(select(Product).where(Product.name == "Coś nieznanego"))
        assert unknown.match_status == "unmatched" and unknown.ingredient_id is None
        pid = unknown.id
    # moderation: confirm requires an ingredient with a matching unit
    bad = client.patch(
        f"/api/v1/admin/products/{pid}", headers=h, json={"match_status": "confirmed", "ingredient_code": "rice"}
    )
    assert bad.status_code == 400 and bad.json()["error"]["code"] == "unit_mismatch"
    ok = client.patch(
        f"/api/v1/admin/products/{pid}", headers=h, json={"match_status": "confirmed", "ingredient_code": "eggs"}
    )
    assert ok.status_code == 200
    logs = client.get("/api/v1/admin/audit-logs", headers=h).json()
    assert {"import", "moderate"} <= {a["action"] for a in logs}


def test_unavailable_provider_is_recorded_not_faked():
    with SessionLocal() as db:
        job = run_provider_import(db, BiedronkaProvider())
        db.commit()
        assert job.status == "failed" and "No public API" in job.errors[0]["error"]
        assert db.get(ImportJob, job.id).stats == {}


def test_providers_status_endpoint(client):
    h = admin_headers.__wrapped__() if hasattr(admin_headers, "__wrapped__") else None
    with SessionLocal() as db:
        u = User(email="admin2@example.org", is_guest=False, is_admin=True)
        db.add(u)
        db.commit()
        h = {"Authorization": f"Bearer {create_access_token(u.id, is_admin=True)}"}
    rows = client.get("/api/v1/admin/providers", headers=h).json()
    demo = next(r for r in rows if r["code"] == "demo")
    lidl = next(r for r in rows if r["code"] == "lidl_api")
    assert demo["available"] and demo["is_demo"]
    assert not lidl["available"] and lidl["reason"]
