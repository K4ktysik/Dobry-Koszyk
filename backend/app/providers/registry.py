from app.providers.base import StoreDataProvider
from app.providers.stores import STORE_PROVIDERS


def scheduled_providers() -> list[StoreDataProvider]:
    """Providers refreshed by the scheduler. Unavailable store providers are polled only for status."""
    from app.providers.demo import DemoProvider
    from app.seeds.loader import SEED_DIR

    return [DemoProvider(SEED_DIR), *(cls() for cls in STORE_PROVIDERS)]
