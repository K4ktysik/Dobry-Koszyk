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

    # Crowd prices (shared by users with consent): publish a (store, ingredient) price only when this many
    # independent devices reported it within the window. Anti-abuse cap per device and day.
    crowd_min_devices: int = 2
    crowd_window_days: int = 60
    crowd_max_per_device_per_day: int = 300
    crowd_refresh_minutes: int = 30
    # Flood protection for POST /observations (on top of the global per-minute limit).
    crowd_ip_requests_per_minute: int = 10
    crowd_ip_items_per_day: int = 1000
    crowd_max_body_bytes: int = 64 * 1024

    # "Stores near me": OpenStreetMap Overpass API, queried by the server with coordinates rounded to ~1 km.
    nearby_enabled: bool = True
    nearby_per_hour: int = 30
    # Brand search (Open Food Facts asks for <= 10 searches/min): server-wide upstream budget + per-client limit.
    off_search_per_minute: int = 8
    off_search_per_hour_per_ip: int = 60
    overpass_url: str = "https://overpass-api.de/api/interpreter"

    # Telegram bot + Mini App (docs/TELEGRAM.md). Without a token the /tg endpoints answer 503.
    telegram_bot_token: str | None = None
    # Public HTTPS address of the Mini App (e.g. https://koszyk.example.com/app/). Empty: the bot asks cloudflared
    # (quick tunnel) for its current address at `telegram_tunnel_metrics_url`.
    telegram_webapp_url: str | None = None
    telegram_tunnel_metrics_url: str | None = None
    # Who runs the service (shown in the privacy policy): name + contact, e.g. "Jan Kowalski, @koszyk_support".
    privacy_controller: str = "(set DK_PRIVACY_CONTROLLER)"
    telegram_init_max_age_seconds: int = 7 * 24 * 3600
    telegram_snapshot_max_bytes: int = 2 * 1024 * 1024
    telegram_snapshot_writes_per_hour: int = 240
    # Receipts (photo -> server OCR) are free for everyone; the daily limit only stops abuse (Tesseract must be
    # installed, as in the Docker image).
    telegram_receipts_per_day: int = 30
    telegram_receipt_max_bytes: int = 10 * 1024 * 1024
    # Telegram Stars prices (XTR). Premium "Family" is a 30-day subscription for the owner and their family;
    # tips are voluntary support that unlocks nothing.
    telegram_premium_stars: int = 99
    telegram_tip_stars: list[int] = [5, 25, 100]
    telegram_family_max_members: int = 6  # including the owner
    # Owner's Telegram user id: /stats and /refund in the bot.
    telegram_admin_id: int | None = None
    # Bot messages (local time, DK_TIMEZONE): expiry reminders every day, Premium price alerts.
    telegram_reminder_hour: int = 9
    telegram_reminder_days: int = 2
    # Promotions marked as demo are never announced as real ones unless this is on (tests, demo servers).
    telegram_alerts_include_demo: bool = False
    # Built Flutter web app served at /app/ (the Mini App). Defaults to apps/mobile/build/web when present.
    web_app_dir: str | None = None

    optimizer_time_limit_seconds: float = 10.0
    optimizer_workers: int = 8
    seed_demo_data: bool = True


@lru_cache
def get_settings() -> Settings:
    return Settings()
