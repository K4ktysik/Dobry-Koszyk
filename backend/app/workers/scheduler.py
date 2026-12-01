"""Background worker: periodic provider refresh with retries and backoff.

Run:  python -m app.workers.scheduler
Interval: DK_PROVIDER_REFRESH_MINUTES. Unavailable providers are recorded as such (never faked).
"""

import logging
import time

from apscheduler.schedulers.blocking import BlockingScheduler

from app.core.config import get_settings
from app.core.db import SessionLocal
from app.providers.registry import scheduled_providers
from app.services.imports import run_provider_import

log = logging.getLogger("dk.worker")


def refresh_all(max_attempts: int = 3) -> list[dict]:
    results = []
    for provider in scheduled_providers():
        if not provider.status().available:
            with SessionLocal() as db:
                run_provider_import(db, provider)  # records 'disabled' status + reason
                db.commit()
            results.append({"provider": provider.code, "status": "unavailable"})
            continue
        for attempt in range(1, max_attempts + 1):
            with SessionLocal() as db:
                job = run_provider_import(db, provider)
                db.commit()
                status = job.status
            if status != "failed":
                break
            time.sleep(min(60, 2**attempt))
        log.info("provider %s -> %s", provider.code, status)
        results.append({"provider": provider.code, "status": status})
    return results


def _daily_open_data() -> None:
    """Once a day: Open Prices + Open Food Facts + dated snapshot (data/snapshots/YYYY-MM-DD)."""
    from app.services.snapshot import daily_sync

    with SessionLocal() as db:
        try:
            log.info("daily open-data sync: %s", daily_sync(db))
        except Exception:  # noqa: BLE001 - keep the scheduler alive, record the failure
            log.exception("daily open-data sync failed")


def _crowd() -> None:
    """Publish prices shared by users (with consent) once enough independent devices agree."""
    from app.services.crowd import run_crowd_aggregation

    with SessionLocal() as db:
        try:
            job = run_crowd_aggregation(db)
            db.commit()
            log.info("crowd prices: %s", job.stats)
        except Exception:  # noqa: BLE001 - keep the scheduler alive, record the failure
            log.exception("crowd aggregation failed")


def main() -> None:
    logging.basicConfig(level=logging.INFO)
    s = get_settings()
    sched = BlockingScheduler(timezone=s.timezone)
    sched.add_job(
        refresh_all, "interval", minutes=s.provider_refresh_minutes, max_instances=1, coalesce=True, next_run_time=None
    )
    # Open Prices + Open Food Facts + dated snapshot, once a day (off-peak, polite to the open-data servers).
    sched.add_job(_daily_open_data, "cron", hour=5, minute=37, max_instances=1, coalesce=True)
    sched.add_job(_crowd, "interval", minutes=s.crowd_refresh_minutes, max_instances=1, coalesce=True)
    log.info("scheduler started, interval=%s min", s.provider_refresh_minutes)
    refresh_all()
    sched.start()


if __name__ == "__main__":
    main()
