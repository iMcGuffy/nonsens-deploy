#!/usr/bin/env bash
set -Eeuo pipefail

APP_ROOT="/opt/apps"
SERVICES=(documenso vaultwarden invoice-ninja n8n metabase shlink formbricks calcom authentik netdata wikijs)

echo "This will pull newer Docker images and restart configured NONSENS services without removing volumes."
read -r -p "Continue? Type YES: " answer
if [[ "$answer" != "YES" ]]; then
  echo "Cancelled."
  exit 0
fi

for service in "${SERVICES[@]}"; do
  dir="$APP_ROOT/$service"
  if [[ ! -f "$dir/docker-compose.yml" ]]; then
    echo "Skipping $service: no docker-compose.yml at $dir"
    continue
  fi

  echo
  echo "==> Updating $service"
  (cd "$dir" && docker compose pull && docker compose up -d)
done

echo
echo "Update pass complete. No Docker volumes were removed."

