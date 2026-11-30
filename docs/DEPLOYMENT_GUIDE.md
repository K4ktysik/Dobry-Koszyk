# Deployment guide

## Backend
1. Managed PostgreSQL 16 (+ optional Redis). Set env vars from `.env.example` (strong `DK_JWT_SECRET`,
   `DK_CORS_ORIGINS`, real OFF User-Agent contact, `DK_SEED_DEMO_DATA=false` in production unless demo intended).
2. Build `infrastructure/docker/backend.Dockerfile`; the container runs `alembic upgrade head`, the idempotent
   seed loader and uvicorn. Run the same image with `python -m app.workers.scheduler` as the worker.
3. Put a TLS reverse proxy (Caddy/nginx/cloud LB) in front; only 443 public.
4. Create the first admin: `python -m app.cli create-admin <email> <password>`.
5. Backups: `scripts/backup.sh` (pg_dump custom format, 14-day retention); test restores regularly
   (`pg_restore --clean`).

## Mobile
- Android: `flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com`
  (signing via `android/key.properties`, never committed). CI builds an APK artifact.
- iOS: on macOS with Xcode: `flutter build ipa --dart-define=API_BASE_URL=...`.
- Web demo: `flutter build web --release` and serve statically.
- App name: `--dart-define=APP_NAME="..."` (and update platform labels in AndroidManifest/Info.plist).

Publishing to Google Play / App Store requires the owner's explicit approval.
