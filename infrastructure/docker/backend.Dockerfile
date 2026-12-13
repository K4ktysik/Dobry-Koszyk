# Stage 1: the Flutter web app = Telegram Mini App, served by the API at /app/ (same origin, one tunnel).
FROM debian:bookworm-slim AS web
RUN apt-get update && apt-get install -y --no-install-recommends git curl unzip xz-utils ca-certificates \
    && rm -rf /var/lib/apt/lists/*
ARG FLUTTER_VERSION=3.50.1
RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git /opt/flutter
ENV PATH=/opt/flutter/bin:$PATH FLUTTER_SUPPRESS_ANALYTICS=true
RUN flutter config --no-analytics --enable-web && flutter precache --web
COPY apps/mobile /src/apps/mobile
WORKDIR /src/apps/mobile
RUN flutter pub get && flutter build web --release --no-web-resources-cdn --base-href /app/

# Stage 2: API + bot.
FROM python:3.13-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
WORKDIR /srv
# Receipt photos from Telegram are read on the server (Polish Tesseract model).
RUN apt-get update && apt-get install -y --no-install-recommends tesseract-ocr tesseract-ocr-pol \
    && rm -rf /var/lib/apt/lists/*
RUN useradd --create-home --uid 10001 app
COPY backend backend
COPY data data
COPY apps/admin apps/admin
COPY --from=web /src/apps/mobile/build/web /srv/web
ENV DK_WEB_APP_DIR=/srv/web
RUN pip install --upgrade pip && pip install ./backend && mkdir -p /srv/data/snapshots && chown app /srv/data/snapshots
WORKDIR /srv/backend
USER app
EXPOSE 8000
# Real client IPs (rate limits) behind a tunnel: FORWARDED_ALLOW_IPS = the proxy's address as seen by the container
# (docker-compose sets the Docker networks). Migrations run automatically on start; the seed loader is idempotent (DK_SEED_DEMO_DATA toggles demo prices).
CMD ["sh", "-c", "alembic upgrade head && python -m app.seeds.loader && uvicorn app.main:app --host 0.0.0.0 --port 8000 --proxy-headers --forwarded-allow-ips \"${FORWARDED_ALLOW_IPS:-127.0.0.1}\""]
