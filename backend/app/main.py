import logging
from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from app.api.v1 import (
    admin,
    auth,
    catalog,
    households,
    meal_plans,
    observations,
    optimize,
    pantry,
    prices,
    profiles,
    recipes,
    shopping_lists,
)
from app.core.config import get_settings
from app.core.errors import install_error_handlers
from app.core.ratelimit import RateLimitMiddleware

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s %(message)s")


def create_app() -> FastAPI:
    s = get_settings()
    app = FastAPI(
        title=f"{s.app_name} API",
        version="0.1.0",
        description="Meal & grocery planner for the Polish market. Money is integer grosze (PLN/100).",
        openapi_url="/api/v1/openapi.json",
        docs_url="/api/docs",
    )
    app.add_middleware(RateLimitMiddleware, per_minute=s.rate_limit_per_minute, redis_url=s.redis_url)
    app.add_middleware(CORSMiddleware, allow_origins=s.cors_origins, allow_methods=["*"], allow_headers=["*"])
    install_error_handlers(app)
    for r in (
        auth,
        profiles,
        catalog,
        recipes,
        meal_plans,
        shopping_lists,
        pantry,
        prices,
        households,
        admin,
        optimize,
        observations,
    ):
        app.include_router(r.router, prefix="/api/v1")

    admin_dir = Path(__file__).resolve().parents[2] / "apps" / "admin"
    if admin_dir.is_dir():  # web admin panel (static SPA talking to /api/v1/admin)
        app.mount("/admin", StaticFiles(directory=admin_dir, html=True), name="admin")

    @app.get("/health", tags=["meta"])
    def health():
        return {"status": "ok", "app": s.app_name, "environment": s.environment}

    return app


app = create_app()
