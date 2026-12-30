#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p backups
file="backups/bookings-$(date -u +%Y%m%dT%H%M%SZ)-$$.dump"
docker compose exec -T db pg_dump -U app -d bookings -Fc > "$file"
echo "Backup: $file"
