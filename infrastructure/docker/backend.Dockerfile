FROM python:3.13-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
WORKDIR /srv
RUN useradd --create-home --uid 10001 app
COPY backend backend
COPY data data
COPY apps/admin apps/admin
RUN pip install --upgrade pip && pip install ./backend && mkdir -p /srv/data/snapshots && chown app /srv/data/snapshots
WORKDIR /srv/backend
USER app
EXPOSE 8000
# Migrations run automatically on start; the seed loader is idempotent (DK_SEED_DEMO_DATA toggles demo prices).
CMD ["sh", "-c", "alembic upgrade head && python -m app.seeds.loader && uvicorn app.main:app --host 0.0.0.0 --port 8000 --proxy-headers"]
