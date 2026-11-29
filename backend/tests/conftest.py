"""Test setup: dedicated Postgres DB (DK_TEST_DATABASE_URL), fixed clock, deterministic solver."""

import os
from datetime import datetime
from zoneinfo import ZoneInfo

os.environ.setdefault(
    "DK_DATABASE_URL",
    os.environ.get("DK_TEST_DATABASE_URL", "postgresql+psycopg://dk:dk@localhost:5432/dobry_koszyk_test"),
)
os.environ["DK_OPTIMIZER_WORKERS"] = "1"
os.environ["DK_OPTIMIZER_TIME_LIMIT_SECONDS"] = "4"
os.environ["DK_RATE_LIMIT_PER_MINUTE"] = "0"
os.environ["DK_OPEN_FOOD_FACTS_ENABLED"] = "false"

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402

from app.core import clock  # noqa: E402
from app.core.db import Base, SessionLocal, engine  # noqa: E402

FROZEN = datetime(2026, 12, 7, 10, 0, tzinfo=ZoneInfo("Europe/Warsaw"))  # Monday


@pytest.fixture(scope="session", autouse=True)
def database():
    import app.models  # noqa: F401
    from app.seeds.loader import load_all

    clock.freeze(FROZEN)
    Base.metadata.drop_all(engine)
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        load_all(db, demo=True)
    yield
    clock.freeze(None)


@pytest.fixture(autouse=True)
def frozen_clock():
    clock.freeze(FROZEN)
    yield


@pytest.fixture
def client():
    from app.main import app

    return TestClient(app)


class Api:
    def __init__(self, client: TestClient, token: str):
        self.c, self.h = client, {"Authorization": f"Bearer {token}"}

    def get(self, url, **kw):
        return self.c.get(f"/api/v1{url}", headers={**self.h, **kw.pop("headers", {})}, **kw)

    def post(self, url, json=None, **kw):
        return self.c.post(f"/api/v1{url}", json=json, headers={**self.h, **kw.pop("headers", {})}, **kw)

    def put(self, url, json=None):
        return self.c.put(f"/api/v1{url}", json=json, headers=self.h)

    def patch(self, url, json=None):
        return self.c.patch(f"/api/v1{url}", json=json, headers=self.h)

    def delete(self, url):
        return self.c.delete(f"/api/v1{url}", headers=self.h)


def new_user(
    client,
    *,
    stores=("biedronka", "lidl", "kaufland"),
    equipment=("electric_stove", "oven", "fridge"),
    budget=None,
    meals=("lunch",),
    days=(0, 1, 2),
    mode="cheapest",
    **prefs,
) -> Api:
    r = client.post("/api/v1/auth/guest", json={"language": "pl"})
    assert r.status_code == 201
    api = Api(client, r.json()["access_token"])
    assert api.put("/profiles/me/stores", {"codes": list(stores)}).status_code == 200
    assert api.put("/profiles/me/equipment", {"codes": list(equipment)}).status_code == 200
    if budget is not None:
        assert api.put("/profiles/me/budget", {"amount_pln": str(budget), "period": "week"}).status_code == 200
    body = {
        "meal_types": list(meals),
        "plan_days": list(days),
        "cook_days": list(days),
        "optimization_mode": mode,
        "max_stores": prefs.pop("max_stores", 3),
        **prefs,
    }
    assert api.patch("/profiles/me/preferences", body).status_code == 200
    return api


@pytest.fixture
def make_user(client):
    return lambda **kw: new_user(client, **kw)
