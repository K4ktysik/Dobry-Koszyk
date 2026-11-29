"""ManualImportProvider — parses admin-supplied CSV or JSON files with offers and promotions.

This is the supported path for real prices until automated, licensed integrations exist.
Offers imported this way get confidence="manual". Format: docs/STORE_INTEGRATION_GUIDE.md.
"""

import csv
import io
import json
from datetime import date
from decimal import Decimal, InvalidOperation

from pydantic import BaseModel, Field, ValidationError, field_validator, model_validator

from app.core.money import pln_to_grosze
from app.core.units import to_base
from app.providers.base import NormalizedOffer, NormalizedPromotion, ProviderStatus, StoreDataProvider
from app.services.pricing import PROMO_KINDS

REQUIRED_PARAMS = {
    "percent": {"percent_bp"},
    "fixed_price": {"price_grosze"},
    "buy_x_get_y": {"buy", "free"},
    "nth_item_discount": {"n", "percent_bp"},
    "multi_buy": {"min_units"},
    "bundle_price": {"qty", "price_grosze"},
}


class PromotionIn(BaseModel):
    kind: str
    params: dict = Field(default_factory=dict)
    valid_from: date
    valid_to: date
    loyalty_program: str | None = None
    requires_coupon_activation: bool = False
    min_qty: int | None = Field(default=None, ge=1)
    max_qty: int | None = Field(default=None, ge=1)
    days_of_week: list[int] | None = None
    region: str | None = None
    min_basket_pln: Decimal | None = None
    description: str | None = None
    source_url: str | None = None

    @model_validator(mode="after")
    def _check(self):
        if self.kind not in PROMO_KINDS:
            raise ValueError(f"unsupported promotion kind '{self.kind}'")
        missing = REQUIRED_PARAMS[self.kind] - set(self.params)
        if self.kind == "multi_buy" and not ({"unit_price_grosze", "percent_bp"} & set(self.params)):
            missing.add("unit_price_grosze|percent_bp")
        if missing:
            raise ValueError(f"missing params for {self.kind}: {sorted(missing)}")
        if self.valid_to < self.valid_from:
            raise ValueError("valid_to before valid_from")
        if self.days_of_week and any(d < 0 or d > 6 for d in self.days_of_week):
            raise ValueError("days_of_week must be 0..6")
        for v in self.params.values():
            if not isinstance(v, int) or v < 0:
                raise ValueError("promotion params must be non-negative integers (grosze / basis points / counts)")
        return self


class OfferIn(BaseModel):
    store: str
    product_name: str = Field(min_length=2, max_length=255)
    brand: str | None = None
    ean: str | None = None
    ingredient: str | None = None
    package_quantity: Decimal = Field(gt=0)
    package_unit: str
    price_pln: Decimal = Field(gt=0)
    region: str | None = None
    valid_from: date | None = None
    valid_to: date | None = None
    source_url: str | None = None
    promotions: list[PromotionIn] = Field(default_factory=list)

    @field_validator("ean")
    @classmethod
    def _ean(cls, v):
        if v and (not v.isdigit() or len(v) not in (8, 12, 13, 14)):
            raise ValueError("EAN/GTIN must be 8, 12, 13 or 14 digits")
        return v or None


class ParseResult(BaseModel):
    offers: list[OfferIn] = []
    errors: list[dict] = []


def _to_normalized(o: OfferIn) -> NormalizedOffer:
    unit, qty = to_base(o.package_quantity, o.package_unit)
    return NormalizedOffer(
        store_code=o.store,
        product_name=o.product_name,
        brand=o.brand,
        ean=o.ean,
        ingredient_code=o.ingredient,
        package_quantity=qty,
        package_unit=unit.value,
        regular_price_grosze=pln_to_grosze(o.price_pln),
        region=o.region,
        valid_from=o.valid_from,
        valid_to=o.valid_to,
        source_url=o.source_url,
        promotions=[
            NormalizedPromotion(
                kind=p.kind,
                params=p.params,
                valid_from=p.valid_from,
                valid_to=p.valid_to,
                loyalty_program_code=p.loyalty_program,
                requires_coupon_activation=p.requires_coupon_activation,
                min_qty=p.min_qty,
                max_qty=p.max_qty,
                days_of_week=p.days_of_week,
                region=p.region,
                min_basket_grosze=pln_to_grosze(p.min_basket_pln) if p.min_basket_pln else None,
                description=p.description,
                source_url=p.source_url or o.source_url,
            )
            for p in o.promotions
        ],
    )


def parse_json(content: bytes) -> ParseResult:
    res = ParseResult()
    try:
        data = json.loads(content.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError) as e:
        res.errors.append({"row": None, "error": f"invalid JSON: {e}"})
        return res
    items = data.get("offers", data) if isinstance(data, dict) else data
    if not isinstance(items, list):
        res.errors.append({"row": None, "error": "expected a list of offers or {'offers': [...]}"})
        return res
    for i, item in enumerate(items):
        try:
            res.offers.append(OfferIn.model_validate(item))
        except ValidationError as e:
            res.errors.append({"row": i, "error": e.errors(include_url=False, include_context=False)})
    return res


CSV_COLUMNS = [
    "store",
    "product_name",
    "brand",
    "ean",
    "ingredient",
    "package_quantity",
    "package_unit",
    "price_pln",
    "region",
    "valid_from",
    "valid_to",
    "source_url",
    "promo_kind",
    "promo_params",
    "promo_valid_from",
    "promo_valid_to",
    "promo_loyalty_program",
    "promo_coupon",
    "promo_min_qty",
    "promo_max_qty",
    "promo_days",
    "promo_description",
]


def parse_csv(content: bytes) -> ParseResult:
    res = ParseResult()
    try:
        text = content.decode("utf-8-sig")
    except UnicodeDecodeError:
        res.errors.append({"row": None, "error": "file must be UTF-8"})
        return res
    sample = text[:2048]
    delimiter = ";" if sample.count(";") > sample.count(",") else ","
    for i, row in enumerate(csv.DictReader(io.StringIO(text), delimiter=delimiter), start=2):
        row = {k.strip(): (v.strip() if isinstance(v, str) else v) for k, v in row.items() if k}
        try:
            offer = {k: (row.get(k) or None) for k in CSV_COLUMNS[:12]}
            for k in ("package_quantity", "price_pln"):
                if offer[k]:
                    offer[k] = offer[k].replace(",", ".")
            promos = []
            if row.get("promo_kind"):
                promos.append(
                    {
                        "kind": row["promo_kind"],
                        "params": json.loads(row.get("promo_params") or "{}"),
                        "valid_from": row.get("promo_valid_from"),
                        "valid_to": row.get("promo_valid_to"),
                        "loyalty_program": row.get("promo_loyalty_program") or None,
                        "requires_coupon_activation": (row.get("promo_coupon") or "").lower()
                        in ("1", "true", "tak", "yes"),
                        "min_qty": row.get("promo_min_qty") or None,
                        "max_qty": row.get("promo_max_qty") or None,
                        "days_of_week": [int(d) for d in row["promo_days"].split("|")]
                        if row.get("promo_days")
                        else None,
                        "description": row.get("promo_description") or None,
                    }
                )
            offer["promotions"] = promos
            res.offers.append(OfferIn.model_validate(offer))
        except (ValidationError, json.JSONDecodeError, InvalidOperation, ValueError) as e:
            err = e.errors(include_url=False, include_context=False) if isinstance(e, ValidationError) else str(e)
            res.errors.append({"row": i, "error": err})
    return res


class ManualImportProvider(StoreDataProvider):
    code = "manual_import"
    name = "Manual import (CSV/JSON)"
    kind = "manual"
    confidence = "manual"
    license_note = "Data entered or uploaded by administrators; the uploader is responsible for the right to use it."

    def __init__(self, parsed: ParseResult | None = None):
        self.parsed = parsed or ParseResult()

    def status(self) -> ProviderStatus:
        return ProviderStatus(self.code, self.name, True, self.kind, False, ["prices", "promotions", "catalog"])

    def fetch_offers(self, today: date) -> list[NormalizedOffer]:
        return [_to_normalized(o) for o in self.parsed.offers]
