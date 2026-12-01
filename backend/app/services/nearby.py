"""Grocery stores near a point, from OpenStreetMap (Overpass API, © OpenStreetMap contributors, ODbL).

Privacy: coordinates are rounded to 2 decimals (~1 km) before they leave the server and are never stored;
results are cached per rounded point so repeated requests do not hit Overpass.
"""

from __future__ import annotations

import math
import time
import unicodedata
from collections.abc import Callable

import httpx

from app.core.config import get_settings

ATTRIBUTION = "© OpenStreetMap contributors (ODbL)"
CHAINS = {
    "biedronka": ["biedronka"],
    "lidl": ["lidl"],
    "kaufland": ["kaufland"],
    "auchan": ["auchan"],
    "carrefour": ["carrefour"],
    "dino": ["dino"],
    "stokrotka": ["stokrotka"],
    "netto": ["netto"],
    "aldi": ["aldi"],
    "zabka": ["zabka"],
    "intermarche": ["intermarche"],
    "leclerc": ["leclerc"],
}
_CACHE: dict[tuple, tuple[float, list[dict]]] = {}
_TTL_S = 7 * 24 * 3600
_MAX_CACHE = 2000


def _norm(s: str | None) -> str:
    s = (s or "").lower().replace("ł", "l")
    return "".join(c for c in unicodedata.normalize("NFKD", s) if not unicodedata.combining(c))


def chain_code(tags: dict) -> str | None:
    text = " ".join(_norm(tags.get(k)) for k in ("brand", "name", "operator"))
    for code, keys in CHAINS.items():
        if any(k in text for k in keys):
            return code
    return None


def _distance_m(lat1: float, lon1: float, lat2: float, lon2: float) -> int:
    r = 6371000
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return int(2 * r * math.asin(math.sqrt(a)))


def _overpass(lat: float, lon: float, radius_m: int) -> dict:
    q = (
        f'[out:json][timeout:15];(nwr["shop"~"^(supermarket|convenience|discount|grocery|greengrocer)$"]'
        f"(around:{radius_m},{lat},{lon}););out center 80;"
    )
    r = httpx.post(
        get_settings().overpass_url,
        data={"data": q},
        timeout=20,
        headers={"User-Agent": get_settings().open_food_facts_user_agent},
    )
    r.raise_for_status()
    return r.json()


def nearby_stores(
    lat: float, lon: float, radius_m: int = 1500, fetch: Callable[[float, float, int], dict] | None = None
) -> list[dict]:
    lat, lon = round(lat, 2), round(lon, 2)
    radius_m = max(300, min(radius_m, 3000))
    key = (lat, lon, radius_m)
    hit = _CACHE.get(key)
    if hit and time.monotonic() - hit[0] < _TTL_S:
        return hit[1]
    data = (fetch or _overpass)(lat, lon, radius_m)
    out = []
    for el in data.get("elements", []):
        tags = el.get("tags") or {}
        name = tags.get("name") or tags.get("brand")
        if not name:
            continue
        elat = el.get("lat") or (el.get("center") or {}).get("lat")
        elon = el.get("lon") or (el.get("center") or {}).get("lon")
        if elat is None or elon is None:
            continue
        street = " ".join(x for x in (tags.get("addr:street"), tags.get("addr:housenumber")) if x)
        out.append(
            {
                "osm_id": f"{el.get('type', 'node')[0]}{el.get('id')}",
                "name": name,
                "store_code": chain_code(tags),
                "address": ", ".join(x for x in (street, tags.get("addr:city")) if x) or None,
                "lat": elat,
                "lon": elon,
                # From the rounded point; the app re-sorts with the exact position it never sends.
                "distance_m": _distance_m(lat, lon, elat, elon),
            }
        )
    out.sort(key=lambda s: s["distance_m"])
    if len(_CACHE) >= _MAX_CACHE:
        _CACHE.clear()
    _CACHE[key] = (time.monotonic(), out)
    return out
