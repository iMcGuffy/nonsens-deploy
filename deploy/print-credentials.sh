#!/usr/bin/env bash
set -Eeuo pipefail

APP_ROOT="/opt/apps"
SERVICES=(documenso vaultwarden invoice-ninja n8n metabase shlink formbricks calcom authentik netdata wikijs)
FOUND=()

echo "Generated credential files:"
for service in "${SERVICES[@]}"; do
  file="$APP_ROOT/$service/GENERATED_CREDENTIALS.txt"
  if [[ -f "$file" ]]; then
    echo " - $file"
    FOUND+=("$file")
  else
    echo " - missing: $file"
  fi
done

echo
echo "Secrets are not printed by default."
read -r -p "Print full generated secrets now? Type PRINT: " answer
if [[ "$answer" != "PRINT" ]]; then
  echo "Cancelled. No secrets printed."
  exit 0
fi

for file in "${FOUND[@]}"; do
  echo
  echo "===== $file ====="
  cat "$file"
done

