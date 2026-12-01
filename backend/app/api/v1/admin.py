"""Admin API (used by the web admin panel). Every data change is written to audit_logs."""

from datetime import date
from decimal import Decimal
from typing import Literal

from fastapi import APIRouter, Depends, File, Form, UploadFile
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.api.deps import admin_user
from app.core.db import get_db
from app.core.errors import AppError, NotFound
from app.core.money import pln_to_grosze
from app.models import AuditLog, DataSource, ImportJob, Ingredient, PriceObservation, Product, ProductOffer, Store, User
from app.providers.manual_import import ManualImportProvider, OfferIn, PromotionIn, parse_csv, parse_json
from app.providers.registry import scheduled_providers
from app.services.accounts import audit
from app.services.imports import run_provider_import

router = APIRouter(prefix="/admin", tags=["admin"])
MAX_UPLOAD = 5 * 1024 * 1024


def _job(j: ImportJob) -> dict:
    return {
        "id": j.id,
        "data_source_id": j.data_source_id,
        "status": j.status,
        "started_at": j.started_at,
        "finished_at": j.finished_at,
        "stats": j.stats,
        "errors": j.errors[:50],
    }


@router.post("/imports", status_code=201)
async def import_file(
    file: UploadFile = File(...),
    fmt: Literal["csv", "json"] | None = Form(default=None),
    db: Session = Depends(get_db),
    admin: User = Depends(admin_user),
):
    content = await file.read(MAX_UPLOAD + 1)
    if len(content) > MAX_UPLOAD:
        raise AppError("File too large (max 5 MB)", code="file_too_large", status_code=413)
    fmt = fmt or ("json" if (file.filename or "").lower().endswith(".json") else "csv")
    parsed = parse_json(content) if fmt == "json" else parse_csv(content)
    job = run_provider_import(db, ManualImportProvider(parsed))
    job.errors = parsed.errors + job.errors
    job.stats = {**job.stats, "parse_errors": len(parsed.errors)}
    if parsed.errors and job.status == "ok":
        job.status = "partial"
    audit(db, admin.id, "import", "import_jobs", job.id, after={"file": file.filename, "stats": job.stats})
    db.commit()
    return _job(job)


class OfferCreate(OfferIn):
    pass


@router.post("/offers", status_code=201)
def create_offer(body: OfferCreate, db: Session = Depends(get_db), admin: User = Depends(admin_user)):
    """Manual price entry for a single product (same validation and pipeline as file imports)."""
    from app.providers.manual_import import ParseResult

    job = run_provider_import(db, ManualImportProvider(ParseResult(offers=[body])))
    audit(db, admin.id, "create", "product_offers", job.id, after=body.model_dump(mode="json"))
    db.commit()
    return _job(job)


@router.get("/imports")
def imports(db: Session = Depends(get_db), admin: User = Depends(admin_user)):
    return [_job(j) for j in db.scalars(select(ImportJob).order_by(ImportJob.id.desc()).limit(100))]


@router.get("/providers")
def providers(db: Session = Depends(get_db), admin: User = Depends(admin_user)):
    sources = {d.code: d for d in db.scalars(select(DataSource))}
    out = []
    for p in scheduled_providers():
        st = p.status()
        ds = sources.get(p.code)
        out.append(
            {
                **st.__dict__,
                "last_success_at": ds.last_success_at if ds else None,
                "last_error": ds.last_error if ds else None,
                "db_status": ds.status if ds else None,
            }
        )
    return out


@router.post("/providers/{code}/refresh")
def refresh(code: str, db: Session = Depends(get_db), admin: User = Depends(admin_user)):
    prov = next((p for p in scheduled_providers() if p.code == code), None)
    if prov is None:
        raise NotFound("Unknown provider")
    job = run_provider_import(db, prov)
    audit(db, admin.id, "refresh", "data_sources", code, after={"status": job.status})
    db.commit()
    return _job(job)


@router.get("/products")
def products(
    match_status: str | None = None,
    limit: int = 100,
    offset: int = 0,
    db: Session = Depends(get_db),
    admin: User = Depends(admin_user),
):
    q = select(Product)
    if match_status:
        q = q.where(Product.match_status == match_status)
    total = db.scalar(select(func.count()).select_from(q.subquery()))
    ings = {i.id: i.code for i in db.scalars(select(Ingredient))}
    rows = db.scalars(q.order_by(Product.id).limit(min(limit, 500)).offset(offset))
    return {
        "total": total,
        "items": [
            {
                "id": p.id,
                "name": p.name,
                "brand": p.brand,
                "package_quantity": p.package_quantity,
                "unit": p.package_unit,
                "ingredient_code": ings.get(p.ingredient_id),
                "match_status": p.match_status,
                "match_confidence": p.match_confidence,
            }
            for p in rows
        ],
    }


class ProductMatchIn(BaseModel):
    match_status: Literal["confirmed", "rejected"]
    ingredient_code: str | None = None


@router.patch("/products/{product_id}")
def moderate(product_id: int, body: ProductMatchIn, db: Session = Depends(get_db), admin: User = Depends(admin_user)):
    p = db.get(Product, product_id)
    if p is None:
        raise NotFound("Product not found")
    before = {"ingredient_id": p.ingredient_id, "match_status": p.match_status}
    if body.match_status == "confirmed":
        code = body.ingredient_code
        ing = (
            db.scalar(select(Ingredient).where(Ingredient.code == code))
            if code
            else db.get(Ingredient, p.ingredient_id or 0)
        )
        if ing is None:
            raise AppError("ingredient_code required to confirm", code="ingredient_required")
        if ing.base_unit != p.package_unit:
            raise AppError("Product unit does not match ingredient base unit", code="unit_mismatch")
        p.ingredient_id = ing.id
    else:
        p.ingredient_id = None
    p.match_status = body.match_status
    p.match_confidence = 100 if body.match_status == "confirmed" else 0
    audit(
        db,
        admin.id,
        "moderate",
        "products",
        p.id,
        before,
        {"ingredient_id": p.ingredient_id, "match_status": p.match_status},
    )
    db.commit()
    return {"id": p.id, "match_status": p.match_status, "ingredient_id": p.ingredient_id}


class OfferPatch(BaseModel):
    price_pln: Decimal | None = Field(default=None, gt=0)
    is_active: bool | None = None


@router.patch("/offers/{offer_id}")
def patch_offer(offer_id: int, body: OfferPatch, db: Session = Depends(get_db), admin: User = Depends(admin_user)):
    o = db.get(ProductOffer, offer_id)
    if o is None:
        raise NotFound("Offer not found")
    before = {"price": o.regular_price_grosze, "is_active": o.is_active}
    if body.price_pln is not None:
        from app.core import clock
        from app.models import PriceHistory

        o.regular_price_grosze = pln_to_grosze(body.price_pln)
        o.confidence, o.fetched_at = "manual", clock.now()
        db.add(
            PriceHistory(
                product_id=o.product_id,
                store_id=o.store_id,
                price_grosze=o.regular_price_grosze,
                observed_at=clock.now(),
                source="manual",
                data_source_id=o.data_source_id,
            )
        )
    if body.is_active is not None:
        o.is_active = body.is_active
    audit(
        db,
        admin.id,
        "update",
        "product_offers",
        o.id,
        before,
        {"price": o.regular_price_grosze, "is_active": o.is_active},
    )
    db.commit()
    return {"id": o.id, "regular_price_grosze": o.regular_price_grosze, "is_active": o.is_active}


@router.get("/audit-logs")
def audit_logs(limit: int = 200, db: Session = Depends(get_db), admin: User = Depends(admin_user)):
    return [
        {
            "id": a.id,
            "user_id": a.user_id,
            "action": a.action,
            "entity": a.entity,
            "entity_id": a.entity_id,
            "before": a.before,
            "after": a.after,
            "created_at": a.created_at,
        }
        for a in db.scalars(select(AuditLog).order_by(AuditLog.id.desc()).limit(min(limit, 1000)))
    ]


@router.get("/stats")
def stats(db: Session = Depends(get_db), admin: User = Depends(admin_user)):
    return {
        "users": db.scalar(select(func.count(User.id))),
        "stores": {s.code: s.integration_status for s in db.scalars(select(Store))},
        "active_offers": db.scalar(select(func.count(ProductOffer.id)).where(ProductOffer.is_active.is_(True))),
        "products_needing_moderation": db.scalar(
            select(func.count(Product.id)).where(Product.match_status.in_(["auto", "unmatched"]))
        ),
        "today": date.today(),
    }


_ = PromotionIn  # re-exported for OpenAPI schema generation


# ------------------------------------------------------------------ crowd prices (moderation)


@router.get("/observations")
def list_observations(
    status: Literal["accepted", "review", "rejected"] = "review",
    limit: int = 200,
    db: Session = Depends(get_db),
    admin: User = Depends(admin_user),
):
    rows = db.scalars(
        select(PriceObservation)
        .where(PriceObservation.status == status)
        .order_by(PriceObservation.received_at.desc())
        .limit(min(limit, 1000))
    ).all()
    ings = {i.id: i.code for i in db.scalars(select(Ingredient))}
    stores = {s.id: s.code for s in db.scalars(select(Store))}
    return {
        "items": [
            {
                "id": o.id,
                "ingredient": ings.get(o.ingredient_id),
                "generic_code": o.generic_code,
                "product_name": o.product_name,
                "store": stores.get(o.store_id) if o.store_id else None,
                "store_name": o.store_name,
                "package_milli": o.package_milli,
                "price_grosze": o.price_grosze,
                "regular_price_grosze": o.regular_price_grosze,
                "discounted": o.discounted,
                "loyalty_card": o.loyalty_card,
                "source": o.source,
                "observed_at": o.observed_at,
                "status": o.status,
                "reason": o.status_reason,
            }
            for o in rows
        ]
    }


class ObservationStatus(BaseModel):
    status: Literal["accepted", "rejected"]


@router.patch("/observations/{obs_id}")
def moderate_observation(
    obs_id: int, body: ObservationStatus, db: Session = Depends(get_db), admin: User = Depends(admin_user)
):
    o = db.get(PriceObservation, obs_id)
    if o is None:
        raise NotFound("Observation not found")
    if body.status == "accepted" and o.store_id is None:
        raise AppError("Assign a known store chain first", code="unknown_chain")
    before = {"status": o.status}
    o.status, o.status_reason = body.status, "moderated"
    audit(db, admin.id, "moderate", "price_observations", o.id, before=before, after={"status": o.status})
    db.commit()
    return {"id": o.id, "status": o.status}


@router.post("/crowd/aggregate")
def aggregate_crowd(db: Session = Depends(get_db), admin: User = Depends(admin_user)):
    """Publish crowd prices now (the worker also does this every DK_CROWD_REFRESH_MINUTES)."""
    from app.services.crowd import run_crowd_aggregation

    job = run_crowd_aggregation(db)
    audit(db, admin.id, "aggregate", "import_jobs", job.id, after={"stats": job.stats})
    db.commit()
    return _job(job)
