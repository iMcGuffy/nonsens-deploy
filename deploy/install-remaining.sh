#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_ROOT="/opt/apps"
NGINX_AVAILABLE="/etc/nginx/sites-available"
NGINX_ENABLED="/etc/nginx/sites-enabled"

SERVICES=(
  "documenso|sign.nonsens.io|3010|Documenso|Post-install SMTP and signing settings should be reviewed."
  "vaultwarden|vault.nonsens.io|3011|Vaultwarden|Use the generated admin token to finish admin setup."
  "invoice-ninja|billing.nonsens.io|3012|Invoice Ninja|Run browser setup and configure SMTP before sending invoices."
  "n8n|automate.nonsens.io|3013|n8n|Create the owner account in the browser after first launch."
  "metabase|bi.nonsens.io|3014|Metabase|Complete the first-run setup wizard."
  "shlink|go.nonsens.io|3015|Shlink|Use the generated API key for CLI or web clients."
  "formbricks|forms.nonsens.io|3017|Formbricks|Review production settings, SMTP, and signup controls."
  "calcom|booking.nonsens.io|3018|Cal.com / Cal.diy|Complex service; migrations and manual post-install configuration may be required."
  "authentik|auth.nonsens.io|3020|Authentik|Needs at least 2 CPU cores and 2 GB RAM; review bootstrap admin setup."
  "netdata|monitor.nonsens.io|3021|Netdata|Optional Netdata Cloud claiming can be added later."
  "wikijs|docs.nonsens.io|3022|Wiki.js|Create the first admin account in the browser."
)

STARTED=()
SKIPPED=()
WARNINGS=()

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1"
    exit 1
  fi
}

secret_hex() {
  openssl rand -hex "${1:-32}"
}

secret_base64() {
  openssl rand -base64 "${1:-48}" | tr -d '\n'
}

replace_in_file() {
  local file="$1"
  local from="$2"
  local to="$3"
  local escaped
  escaped="$(printf '%s' "$to" | sed -e 's/[\/&]/\\&/g')"
  sed -i "s/${from}/${escaped}/g" "$file"
}

write_credential() {
  local file="$1"
  local key="$2"
  local value="$3"
  printf '%s=%s\n' "$key" "$value" >> "$file"
}

generate_env() {
  local service="$1"
  local domain="$2"
  local app_dir="$APP_ROOT/$service"
  local example="$REPO_ROOT/deploy/env-examples/$service.env.example"
  local env_file="$app_dir/.env"
  local credentials="$app_dir/GENERATED_CREDENTIALS.txt"

  if [[ -f "$env_file" ]]; then
    echo "Keeping existing env: $env_file"
    chmod 600 "$env_file"
    if grep -q "CHANGE_ME" "$env_file"; then
      WARNINGS+=("$service: existing .env contains CHANGE_ME placeholders; review manually because the installer will not overwrite it.")
    fi
    return 0
  fi

  if [[ ! -f "$example" ]]; then
    WARNINGS+=("$service: missing env example $example")
    return 1
  fi

  cp "$example" "$env_file"
  : > "$credentials"
  chmod 600 "$env_file" "$credentials"

  {
    echo "Generated credentials for $service"
    echo "Created: $(date -u +"%Y-%m-%dT%H:%M:%SZ")"
    echo "Store this file securely. Do not commit it."
    echo
  } > "$credentials"

  local db_pass root_pass app_key token secret secondary jwt cron encryption bootstrap
  db_pass="$(secret_hex 32)"
  root_pass="$(secret_hex 32)"
  app_key="base64:$(secret_base64 32)"
  token="$(secret_hex 32)"
  secret="$(secret_base64 48)"
  secondary="$(secret_base64 48)"
  jwt="$(secret_hex 32)"
  cron="$(secret_hex 32)"
  encryption="$(secret_hex 32)"
  bootstrap="$(secret_base64 24)"

  replace_in_file "$env_file" "CHANGE_ME_POSTGRES_PASSWORD" "$db_pass"
  replace_in_file "$env_file" "CHANGE_ME_DB_PASSWORD" "$db_pass"
  replace_in_file "$env_file" "CHANGE_ME_MYSQL_ROOT_PASSWORD" "$root_pass"
  replace_in_file "$env_file" "CHANGE_ME_APP_KEY" "$app_key"
  replace_in_file "$env_file" "CHANGE_ME_ADMIN_TOKEN" "$token"
  replace_in_file "$env_file" "CHANGE_ME_INITIAL_API_KEY" "$token"
  replace_in_file "$env_file" "CHANGE_ME_NEXTAUTH_SECRET" "$secret"
  replace_in_file "$env_file" "CHANGE_ME_AUTHENTIK_SECRET_KEY" "$secret"
  replace_in_file "$env_file" "CHANGE_ME_ENCRYPTION_KEY" "$encryption"
  replace_in_file "$env_file" "CHANGE_ME_SECONDARY_ENCRYPTION_KEY" "$secondary"
  replace_in_file "$env_file" "CHANGE_ME_CALENDSO_ENCRYPTION_KEY" "$encryption"
  replace_in_file "$env_file" "CHANGE_ME_N8N_ENCRYPTION_KEY" "$encryption"
  replace_in_file "$env_file" "CHANGE_ME_CRON_SECRET" "$cron"
  replace_in_file "$env_file" "CHANGE_ME_JWT_SECRET" "$jwt"
  replace_in_file "$env_file" "CHANGE_ME_BOOTSTRAP_PASSWORD" "$bootstrap"
  replace_in_file "$env_file" "CHANGE_ME_BOOTSTRAP_TOKEN" "$token"

  write_credential "$credentials" "DATABASE_PASSWORD" "$db_pass"
  write_credential "$credentials" "MYSQL_ROOT_PASSWORD" "$root_pass"
  write_credential "$credentials" "APP_KEY_OR_SECRET" "$secret"
  write_credential "$credentials" "ENCRYPTION_KEY" "$encryption"
  write_credential "$credentials" "ADMIN_OR_API_TOKEN" "$token"
  write_credential "$credentials" "BOOTSTRAP_PASSWORD" "$bootstrap"
  chmod 600 "$env_file" "$credentials"
  echo "Generated env and credentials for $service"
}

install_service() {
  local service="$1"
  local domain="$2"
  local port="$3"
  local label="$4"
  local note="$5"
  local app_dir="$APP_ROOT/$service"
  local compose_src="$REPO_ROOT/deploy/docker/$service/docker-compose.yml"

  echo
  echo "==> $label ($domain)"
  mkdir -p "$app_dir"

  if [[ ! -f "$compose_src" ]]; then
    SKIPPED+=("$service: missing compose file")
    return 0
  fi

  install -m 644 "$compose_src" "$app_dir/docker-compose.yml"

  if ! generate_env "$service" "$domain"; then
    SKIPPED+=("$service: env generation failed")
    return 0
  fi

  (cd "$app_dir" && docker compose up -d)
  STARTED+=("$service on 127.0.0.1:$port")
  [[ -n "$note" ]] && WARNINGS+=("$service: $note")
}

install_nginx() {
  echo
  echo "==> Installing Nginx site templates"
  mkdir -p "$NGINX_AVAILABLE" "$NGINX_ENABLED"

  for conf in "$REPO_ROOT"/deploy/nginx/*.conf; do
    local name
    name="$(basename "$conf")"
    if [[ -f "$NGINX_AVAILABLE/$name" ]]; then
      echo "Keeping existing Nginx config: $NGINX_AVAILABLE/$name"
    else
      install -m 644 "$conf" "$NGINX_AVAILABLE/$name"
    fi

    if [[ ! -e "$NGINX_ENABLED/$name" ]]; then
      ln -s "$NGINX_AVAILABLE/$name" "$NGINX_ENABLED/$name"
    else
      echo "Keeping existing enabled site link/file: $NGINX_ENABLED/$name"
    fi
  done

  if nginx -t; then
    systemctl reload nginx
    echo "Nginx configuration tested and reloaded."
  else
    echo "Nginx test failed. Not reloading."
    return 1
  fi
}

install_campaigns_placeholder() {
  local app_dir="$APP_ROOT/campaigns-placeholder"
  echo
  echo "==> campaigns.nonsens.io placeholder"
  mkdir -p "$app_dir"
  cp -R "$REPO_ROOT/deploy/apps/campaigns-placeholder/." "$app_dir/"
  WARNINGS+=("campaigns-placeholder: copied app to $app_dir. Install Node dependencies and start with PM2 after reviewing README.")
}

print_certbot_commands() {
  cat <<'CERTBOT'

Certbot commands to run after DNS points to 51.178.86.171:
sudo certbot --nginx -d sign.nonsens.io
sudo certbot --nginx -d vault.nonsens.io
sudo certbot --nginx -d billing.nonsens.io
sudo certbot --nginx -d automate.nonsens.io
sudo certbot --nginx -d bi.nonsens.io
sudo certbot --nginx -d go.nonsens.io
sudo certbot --nginx -d forms.nonsens.io
sudo certbot --nginx -d booking.nonsens.io
sudo certbot --nginx -d campaigns.nonsens.io
sudo certbot --nginx -d auth.nonsens.io
sudo certbot --nginx -d monitor.nonsens.io
sudo certbot --nginx -d docs.nonsens.io
CERTBOT
}

main() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    echo "Run with sudo: sudo ./deploy/install-remaining.sh"
    exit 1
  fi

  require_cmd docker
  require_cmd nginx
  require_cmd openssl
  docker compose version >/dev/null

  for row in "${SERVICES[@]}"; do
    IFS='|' read -r service domain port label note <<< "$row"
    install_service "$service" "$domain" "$port" "$label" "$note"
  done

  install_campaigns_placeholder
  install_nginx || WARNINGS+=("Nginx was not reloaded because nginx -t failed.")

  echo
  echo "================ Deployment summary ================"
  echo "Started services:"
  printf ' - %s\n' "${STARTED[@]:-none}"
  echo
  echo "Skipped services:"
  printf ' - %s\n' "${SKIPPED[@]:-none}"
  echo
  echo "Generated credentials:"
  for row in "${SERVICES[@]}"; do
    IFS='|' read -r service _ <<< "$row"
    echo " - $APP_ROOT/$service/GENERATED_CREDENTIALS.txt"
  done
  echo
  echo "Manual browser setup:"
  echo " - Vaultwarden admin token, n8n owner account, Metabase setup, Shlink API key, Wiki.js admin account"
  echo " - Invoice Ninja, Documenso, Formbricks, Authentik, and Cal.com need careful production review"
  echo " - Cal.com / Cal.diy is complex and may need migrations or manual configuration"
  echo
  echo "Warnings and notes:"
  printf ' - %s\n' "${WARNINGS[@]:-none}"
  print_certbot_commands
}

main "$@"
