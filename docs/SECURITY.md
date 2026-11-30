# Security & privacy

A separate legal (RODO/GDPR) review is required before commercial launch (S0-09, S9-06).

## Implemented
- Passwords: Argon2id (`argon2-cffi`). Admin passwords ≥ 12 chars (CLI).
- JWT (HS256, `DK_JWT_SECRET` ≥ 32 chars, from env only); mobile stores it in `flutter_secure_storage`.
- Authorisation on every household resource by role (viewer/editor/owner); foreign objects → 404; admin API
  requires `is_admin` (tested).
- Health data (allergies, custom allergens) requires explicit consent (`consent_health_data_at`); withdrawal
  deletes it. Data minimisation: guest accounts need no e-mail; no GPS required; no store passwords ever.
- RODO: data export (`GET /profiles/me/export`), account deletion with cascade (`DELETE /profiles/me`).
- Health data is never sent to LLM/third parties (LLM integration not active; must keep this rule).
- Audit log: admin imports/moderation/price edits, consent changes, household roles, account deletion.
- Input validation (Pydantic), parametrised SQL (SQLAlchemy), upload size limit (5 MB), standardized errors
  without stack traces, rate limiting, CORS configurable, idempotency keys.
- Admin panel escapes all rendered values (XSS) and keeps the token in `sessionStorage`.
- No secrets in git (`.env` ignored; `.env.example` placeholders). Container runs as non-root.

## To do
HTTPS termination (reverse proxy), refresh tokens + revocation, admin 2FA (S7-08), CSP headers for /admin,
dependency scanning in CI, retention policy automation (e.g. delete inactive guest accounts after 12 months),
encrypted backups, penetration test (S8-09).

## Reporting
Report vulnerabilities privately to the project owner; do not open public issues.
