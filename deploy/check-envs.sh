#!/usr/bin/env bash
set -Eeuo pipefail

APP_ROOT="/opt/apps"
SERVICES=(documenso vaultwarden invoice-ninja n8n metabase shlink formbricks calcom authentik netdata wikijs)

for service in "${SERVICES[@]}"; do
  env_file="$APP_ROOT/$service/.env"
  credentials="$APP_ROOT/$service/GENERATED_CREDENTIALS.txt"
  echo
  echo "==> $service"

  if [[ ! -f "$env_file" ]]; then
    echo "MISSING .env: $env_file"
  else
    echo ".env exists"
    if grep -q "CHANGE_ME" "$env_file"; then
      echo "WARNING: .env still contains CHANGE_ME placeholders"
    else
      echo "No CHANGE_ME placeholders found"
    fi
  fi

  if [[ -f "$credentials" ]]; then
    echo "GENERATED_CREDENTIALS.txt exists"
  else
    echo "No GENERATED_CREDENTIALS.txt found"
  fi
done

echo
echo "Check complete. No secrets were printed."

