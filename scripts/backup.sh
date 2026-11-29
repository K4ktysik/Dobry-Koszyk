#!/bin/sh
# Nightly PostgreSQL dump with 14-day retention. Runs inside the `backup` compose service.
set -eu
TS=$(date +%Y%m%d-%H%M%S)
pg_dump -h "${PGHOST:-db}" -U "${POSTGRES_USER:-dk}" -Fc "${POSTGRES_DB:-dobry_koszyk}" > "/backups/dk-$TS.dump"
find /backups -name 'dk-*.dump' -mtime +14 -delete
echo "backup ok: dk-$TS.dump"
# Restore: pg_restore -h db -U dk -d dobry_koszyk --clean /backups/dk-<ts>.dump
