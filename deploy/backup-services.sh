#!/usr/bin/env bash
set -Eeuo pipefail

APP_ROOT="/opt/apps"
BACKUP_ROOT="/opt/backups/nonsens/$(date +%F)"
SERVICES=(documenso vaultwarden invoice-ninja n8n metabase shlink formbricks calcom authentik netdata wikijs)

mkdir -p "$BACKUP_ROOT"
chmod 700 "$BACKUP_ROOT"

echo "Creating backup metadata in $BACKUP_ROOT"

for service in "${SERVICES[@]}"; do
  src="$APP_ROOT/$service"
  dest="$BACKUP_ROOT/$service"
  mkdir -p "$dest"

  [[ -f "$src/.env" ]] && install -m 600 "$src/.env" "$dest/.env"
  [[ -f "$src/docker-compose.yml" ]] && install -m 600 "$src/docker-compose.yml" "$dest/docker-compose.yml"
  [[ -f "$src/GENERATED_CREDENTIALS.txt" ]] && install -m 600 "$src/GENERATED_CREDENTIALS.txt" "$dest/GENERATED_CREDENTIALS.txt"

  if [[ -f "$src/docker-compose.yml" ]]; then
    {
      echo "# Database dump notes for $service"
      echo "# Run from $src if you need a live logical dump."
      case "$service" in
        invoice-ninja)
          echo "docker compose exec invoice-ninja-db mariadb-dump -u ninja -p\"\$DB_PASSWORD\" ninja > $dest/invoice-ninja.sql"
          ;;
        vaultwarden|netdata)
          echo "# This service primarily stores data in Docker volumes; snapshot the Docker volume or host backup set."
          ;;
        *)
          echo "docker compose exec ${service}-db pg_dump -U <db_user> <db_name> > $dest/${service}.sql"
          ;;
      esac
    } > "$dest/DATABASE_DUMP_NOTES.txt"
  fi
done

cat > "$BACKUP_ROOT/README.txt" <<'EOF'
This backup contains .env, docker-compose.yml, generated credential files, and dump notes.
It does not remove, restore, or overwrite any Docker volumes.
For full recovery, also back up Docker volumes or create live database dumps per service.
EOF

echo "Backup metadata complete: $BACKUP_ROOT"

