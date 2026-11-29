"""Application configuration loaded from environment variables (see .env.example)."""

from functools import lru_cache

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_prefix="DK_", extra="ignore")

    app_name: str = "Dobry Koszyk"  # temporary product name — change via DK_APP_NAME
    environment: str = "development"
    database_url: str = "postgresql+psycopg://dk:dk@localhost:5432/dobry_koszyk"
    redis_url: str | None = None

    jwt_secret: str = Field(default="change-me-in-production-please-32+chars", min_length=32)
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 60 * 24 * 30

    cors_origins: list[str] = ["*"]
    rate_limit_per_minute: int = 240

    # Timezone used for "today" when evaluating promotion validity and expiry dates.
    timezone: str = "Europe/Warsaw"

    # Data/price freshness: offers older than this are flagged as stale.
    price_stale_after_hours: int = 72
    scheduler_enabled: bool = False
    provider_refresh_minutes: int = 360

    # Optional LLM integration — disabled unless explicitly configured.
    llm_provider: str | None = None  # openai | anthropic | google | openai_compatible
    llm_api_key: str | None = None
    llm_base_url: str | None = None
    llm_model: str | None = None

    open_food_facts_enabled: bool = True
    # OFF asks for "AppName/Version (contact)" — set a real contact address in production.
    open_food_facts_user_agent: str = "DobryKoszyk/0.1 (contact: set DK_OPEN_FOOD_FACTS_USER_AGENT)"

    optimizer_time_limit_seconds: float = 10.0
    optimizer_workers: int = 8
    seed_demo_data: bool = True


@lru_cache
def get_settings() -> Settings:
    return Settings()
