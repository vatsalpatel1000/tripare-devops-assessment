#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
file="${1:-$(find backups -maxdepth 1 -name 'bookings-*.dump' -type f -print 2>/dev/null | sort | tail -n 1)}"
[[ -n "$file" && -f "$file" ]] || { echo 'No backup found; run backup.sh or pass a dump path.' >&2; exit 1; }
# A fresh, isolated database is created per restore; never drop the source database.
name="restore_$(date -u +%Y%m%d%H%M%S)_$$"
docker compose exec -T db createdb -U app "$name"
docker compose exec -T db pg_restore -U app -d "$name" --exit-on-error < "$file"
echo "Restored $file into database $name"
docker compose exec -T db psql -U app -d "$name" -c 'SELECT (SELECT count(*) FROM hotel_bookings) AS bookings, (SELECT count(*) FROM booking_events) AS events;'
