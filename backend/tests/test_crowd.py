"""Crowd prices shared with consent: validation, aggregation into offers for everyone, moderation, deletion,
and the "stores near me" lookup."""

from datetime import timedelta

import pytest
from sqlalchemy import select

from app.api.v1 import observations
from app.core import clock
from app.core.db import SessionLocal
from app.core.security import create_access_token
from app.models import DataSource, Ingredient, PriceObservation, ProductOffer, Store, User
from app.services import nearby
from app.services.crowd import run_crowd_aggregation

DEV_A = "device-aaaaaaaaaaaaaaaa"
DEV_B = "device-bbbbbbbbbbbbbbbb"


@pytest.fixture(autouse=True)
def fresh_limits():
    observations._limits.reset()
    yield


def obs(**kw):
    base = {
        "ingredient_code": "milk",
        "store_code": "netto",
        "package_milli": 1_000_000,
        "price_grosze": 349,
        "observed_at": (clock.now() - timedelta(days=1)).isoformat(),
        "source": "receipt",
    }
    return {**base, **kw}


def submit(client, device, items):
    r = client.post("/api/v1/observations", json={"device_id": device, "items": items})
    assert r.status_code == 200, r.text
    return r.json()


def crowd_offers(store="netto", ingredient="milk"):
    with SessionLocal() as db:
        ds = db.scalar(select(DataSource).where(DataSource.code == "crowd"))
        st = db.scalar(select(Store).where(Store.code == store))
        ing = db.scalar(select(Ingredient).where(Ingredient.code == ingredient))
        if ds is None:
            return []
        return [
            (o.regular_price_grosze, o.confidence, o.fetched_at)
            for o in db.scalars(
                select(ProductOffer).where(
                    ProductOffer.data_source_id == ds.id, ProductOffer.store_id == st.id, ProductOffer.is_active
                )
            )
            if o.product.ingredient_id == ing.id
        ]


def aggregate():
    with SessionLocal() as db:
        job = run_crowd_aggregation(db)
        db.commit()
        return job.stats


def test_validation_statuses(client):
    res = submit(
        client,
        "device-validation-0001",
        [
            obs(ingredient_code="oats", store_code="aldi"),  # plausible, known chain
            obs(ingredient_code="oats", store_code="aldi", price_grosze=5),  # implausibly cheap
            obs(ingredient_code="oats", store_code=None, store_name="Warzywniak u Basi"),  # not a chain
            obs(ingredient_code="nope"),
            obs(observed_at=(clock.now() + timedelta(days=3)).isoformat()),
        ],
    )
    assert [r["status"] for r in res["results"]] == ["accepted", "review", "review", "rejected", "rejected"]
    assert [r["reason"] for r in res["results"]][1:] == [
        "implausible",
        "unknown_chain",
        "unknown_ingredient",
        "bad_date",
    ]


def test_price_is_published_only_when_independent_devices_agree(client):
    submit(client, DEV_A, [obs(price_grosze=349), obs(price_grosze=359)])
    aggregate()
    assert crowd_offers() == []  # one device is not enough (anti-abuse)

    newest = clock.now() - timedelta(hours=3)
    submit(
        client,
        DEV_B,
        [
            obs(price_grosze=369, observed_at=newest.isoformat()),
            obs(price_grosze=199, discounted=True),  # promo price without the regular price: not a regular price
            obs(price_grosze=249, discounted=True, regular_price_grosze=355, loyalty_card=True),
        ],
    )
    aggregate()
    [(price, confidence, fetched_at)] = crowd_offers()
    assert confidence == "user_observed"
    assert price == 357  # median of 349, 359, 369, 355
    assert fetched_at == newest

    bundle = client.get("/api/v1/catalog/prices").json()
    assert any(o["confidence"] == "user_observed" and o["price"] == 357 for o in bundle["offers"])


def test_admin_moderates_review_queue(client):
    with SessionLocal() as db:
        u = User(email="crowd-admin@example.org", is_guest=False, is_admin=True)
        db.add(u)
        db.commit()
        h = {"Authorization": f"Bearer {create_access_token(u.id, is_admin=True)}"}
    submit(client, "device-moderation-001", [obs(ingredient_code="sugar", store_code="aldi", price_grosze=1)])
    items = client.get("/api/v1/admin/observations?status=review", headers=h).json()["items"]
    target = next(i for i in items if i["ingredient"] == "sugar" and i["price_grosze"] == 1)
    assert target["reason"] == "implausible"
    r = client.patch(f"/api/v1/admin/observations/{target['id']}", json={"status": "rejected"}, headers=h)
    assert r.json()["status"] == "rejected"
    assert client.get("/api/v1/admin/observations", headers={}).status_code in (401, 403)
    with SessionLocal() as db:
        assert db.get(PriceObservation, target["id"]).status == "rejected"


def test_nearby_stores_rounds_coordinates_and_maps_chains(client, monkeypatch):
    seen = {}

    def fake(lat, lon, radius):
        seen["args"] = (lat, lon, radius)
        return {
            "elements": [
                {
                    "type": "node",
                    "id": 1,
                    "lat": 52.2301,
                    "lon": 21.0101,
                    "tags": {"shop": "supermarket", "brand": "Lidl", "name": "Lidl"},
                },
                {
                    "type": "way",
                    "id": 2,
                    "center": {"lat": 52.2297, "lon": 21.0099},
                    "tags": {
                        "shop": "convenience",
                        "name": "Żabka",
                        "addr:street": "Marszałkowska",
                        "addr:housenumber": "1",
                        "addr:city": "Warszawa",
                    },
                },
                {
                    "type": "node",
                    "id": 3,
                    "lat": 52.231,
                    "lon": 21.02,
                    "tags": {"shop": "greengrocer", "name": "Warzywniak"},
                },
                {
                    "type": "node",
                    "id": 4,
                    "lat": 52.23,
                    "lon": 21.01,
                    "tags": {"shop": "supermarket"},
                },  # no name: skipped
            ]
        }

    monkeypatch.setattr(nearby, "_overpass", fake)
    nearby._CACHE.clear()
    r = client.get("/api/v1/stores/nearby", params={"lat": 52.229676, "lon": 21.012229})
    assert r.status_code == 200
    assert seen["args"] == (52.23, 21.01, 1500)  # ~1 km precision leaves the server, never the exact position
    items = r.json()["items"]
    assert [i["store_code"] for i in items] == ["lidl", "zabka", None]  # sorted by distance from the rounded point
    assert items[1]["address"] == "Marszałkowska 1, Warszawa" and items[1]["osm_id"] == "w2"
    assert (items[1]["lat"], items[1]["lon"]) == (52.2297, 21.0099)
    assert "OpenStreetMap" in r.json()["attribution"]


def test_users_cannot_delete_or_change_anything(client):
    submit(client, "device-nodelete-00001", [obs(ingredient_code="rice", store_code="aldi", price_grosze=699)])
    for method, url in [
        ("post", "/api/v1/observations/delete"),
        ("delete", "/api/v1/observations"),
        ("delete", "/api/v1/observations/1"),
        ("patch", "/api/v1/observations/1"),
        ("put", "/api/v1/observations/1"),
    ]:
        r = getattr(client, method)(url) if method != "post" else client.post(url, json={"device_id": "x" * 20})
        assert r.status_code in (404, 405), (method, url, r.status_code)
    with SessionLocal() as db:
        assert db.scalar(select(PriceObservation).where(PriceObservation.price_grosze == 699)) is not None


def test_flood_protection(client, monkeypatch):
    from app.core.config import get_settings

    s = get_settings()
    # body too large -> rejected before parsing
    big = {"device_id": "device-flood-0000001", "items": [obs(store_name="x" * 120, store_code=None)] * 100}
    big["padding"] = "y" * (s.crowd_max_body_bytes + 1)
    assert client.post("/api/v1/observations", json=big).status_code == 413
    # more than N requests per minute from one IP
    observations._limits.reset()
    codes = [
        client.post("/api/v1/observations", json={"device_id": f"device-flood-{i:08d}", "items": [obs()]}).status_code
        for i in range(s.crowd_ip_requests_per_minute + 2)
    ]
    assert codes[: s.crowd_ip_requests_per_minute] == [200] * s.crowd_ip_requests_per_minute
    assert codes[-1] == 429
    # daily item cap per IP, even when the device id is rotated
    observations._limits.reset()
    monkeypatch.setattr(s, "crowd_ip_items_per_day", 150)
    first = client.post("/api/v1/observations", json={"device_id": "device-rotate-0000001", "items": [obs()] * 100})
    second = client.post("/api/v1/observations", json={"device_id": "device-rotate-0000002", "items": [obs()] * 100})
    assert (first.status_code, second.status_code) == (200, 429)
    # malformed JSON is a clean 422, not a crash
    observations._limits.reset()
    r = client.post("/api/v1/observations", content=b"{not json", headers={"Content-Type": "application/json"})
    assert r.status_code == 422


def test_nearby_is_rate_limited(client, monkeypatch):
    from app.core.config import get_settings

    monkeypatch.setattr(nearby, "_overpass", lambda lat, lon, r: {"elements": []})
    monkeypatch.setattr(get_settings(), "nearby_per_hour", 3)
    codes = [client.get("/api/v1/stores/nearby", params={"lat": 50 + i / 10, "lon": 20}).status_code for i in range(4)]
    assert codes == [200, 200, 200, 429]


def test_generic_and_named_products_are_accepted_but_not_offered(client):
    res = submit(
        client,
        "device-products-0001",
        [
            obs(ingredient_code=None, generic_code="cola", package_milli=1_500_000, price_grosze=879),
            obs(ingredient_code=None, product_name="Pielmieni Jano 450 g", package_milli=450_000, price_grosze=1369),
            obs(ingredient_code=None, generic_code="no-such-product"),
            obs(ingredient_code=None),  # nothing identifies the product
        ],
    )
    assert [(r["status"], r["reason"]) for r in res["results"]] == [
        ("accepted", None),
        ("accepted", None),
        ("rejected", "unknown_product"),
        ("rejected", "no_product"),
    ]
    with SessionLocal() as db:
        cola = db.scalar(select(PriceObservation).where(PriceObservation.generic_code == "cola"))
        assert cola.ingredient_id is None and cola.price_grosze == 879
    aggregate()  # must not break on observations without an ingredient


def test_brand_search_maps_off_products_caches_and_limits(client, monkeypatch):
    from app.core.config import get_settings
    from app.services import off_search

    calls = []

    def fake(q):
        calls.append(q)
        return {
            "products": [
                {
                    "code": "5900820000011",
                    "product_name_pl": "Mleko UHT",
                    "brands": "Łaciate, Mlekpol",
                    "product_quantity": "1000",
                    "product_quantity_unit": "ml",
                    "nutriments": {"fat_100g": 3.2},
                    "categories_tags": ["en:dairies", "en:milks"],
                },
                {"code": "1", "product_name": "Pierogi ruskie", "product_quantity": 450, "categories_tags": []},
                {"code": "2", "product_name": ""},  # no name: skipped
            ]
        }

    monkeypatch.setattr(off_search, "_fetch", fake)
    off_search._CACHE.clear()
    r = client.get("/api/v1/products/search", params={"q": "mleko łaciate"})
    assert r.status_code == 200
    items = r.json()["items"]
    assert items[0] == {
        "code": "5900820000011",
        "name": "Mleko UHT",
        "brand": "Łaciate",
        "variant": "3,2%",
        "unit": "ml",
        "package_milli": 1_000_000,
        "category": "dairy",
    }
    assert (items[1]["unit"], items[1]["package_milli"], items[1]["variant"]) == ("g", 450_000, None)
    assert len(items) == 2 and "Open Food Facts" in r.json()["attribution"]
    client.get("/api/v1/products/search", params={"q": "Mleko Łaciate"})
    assert len(calls) == 1  # cached (normalised query)

    # server-wide upstream budget protects Open Food Facts
    monkeypatch.setattr(get_settings(), "off_search_per_minute", 0)
    assert client.get("/api/v1/products/search", params={"q": "chipsy"}).status_code == 503
    # per-client limit
    monkeypatch.setattr(get_settings(), "off_search_per_hour_per_ip", 1)
    assert client.get("/api/v1/products/search", params={"q": "mleko laciate"}).status_code == 429
