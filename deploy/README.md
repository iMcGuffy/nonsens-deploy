# NONSENS Remaining Services Deployment

This repository contains deployment files only. It stores Docker Compose files, Nginx templates, `.env.example` templates, helper scripts, documentation, and placeholder app code.

It must not contain real `.env` files, passwords, tokens, database data, uploaded files, or generated credentials.

## Services

| Subdomain | Service | Port |
| --- | --- | --- |
| sign.nonsens.io | Documenso | 3010 |
| vault.nonsens.io | Vaultwarden | 3011 |
| billing.nonsens.io | Invoice Ninja | 3012 |
| automate.nonsens.io | n8n | 3013 |
| bi.nonsens.io | Metabase | 3014 |
| go.nonsens.io | Shlink | 3015 |
| forms.nonsens.io | Formbricks | 3017 |
| booking.nonsens.io | Cal.com / Cal.diy | 3018 |
| campaigns.nonsens.io | Next.js placeholder via PM2 | 3019 |
| auth.nonsens.io | Authentik | 3020 |
| monitor.nonsens.io | Netdata | 3021 |
| docs.nonsens.io | Wiki.js | 3022 |

Authentik, Cal.com, Formbricks, Invoice Ninja, and Documenso need careful configuration after first launch. Authentik is suitable for small production/test Docker Compose deployments, but expects at least 2 CPU cores and 2 GB RAM.

## Local Windows Workflow

```powershell
cd E:\nonsens-deploy
git status
git add .
git commit -m "Add remaining NONSENS deployment services"
git push
```

## VPS Workflow

```bash
cd /opt/apps
git clone git@github.com:Guff-LLC/nonsens-deploy.git
cd nonsens-deploy
chmod +x deploy/*.sh
sudo ./deploy/install-remaining.sh
```

The installer is safe to rerun. For each service, it creates `/opt/apps/<service>`, copies `docker-compose.yml`, and creates `/opt/apps/<service>/.env` only if it does not already exist. Existing `.env` files are never overwritten.

Existing Nginx site files in `/etc/nginx/sites-available` are also preserved. Missing site files are installed and enabled with symlinks.

Generated secrets are created on the VPS with `openssl` and saved to:

```bash
/opt/apps/<service>/GENERATED_CREDENTIALS.txt
```

Both `.env` and `GENERATED_CREDENTIALS.txt` are set to mode `600`.

## DNS A Records

Point these A records to `51.178.86.171`:

```text
sign
vault
billing
automate
bi
go
forms
booking
campaigns
auth
monitor
docs
```

## Certbot Commands

Run these after DNS resolves to the VPS:

```bash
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
```

## Recommended Start Order

1. Netdata
2. Vaultwarden
3. n8n
4. Metabase
5. Shlink
6. Wiki.js
7. Invoice Ninja
8. Documenso
9. Formbricks
10. Authentik
11. Cal.com / Cal.diy
12. campaigns placeholder

The installer starts Docker services automatically. The campaigns placeholder is copied to `/opt/apps/campaigns-placeholder` and should be started with PM2:

```bash
cd /opt/apps/campaigns-placeholder
npm install
npm run build
pm2 start npm --name nonsens-campaigns -- start
pm2 save
```

## Database Handling

GitHub stores compose files and env examples only.

Real databases live on the VPS in Docker volumes or under `/opt/apps/<service>`. Never commit database data to GitHub. Never commit `.env` files. Generated credentials live only on the VPS.

Do not run:

```bash
docker compose down -v
```

That deletes volumes.

## Manual Setup Notes

Vaultwarden: use the generated `ADMIN_TOKEN` to enter the admin area, then decide whether to keep admin access enabled.

n8n: create the owner account after the first launch.

Metabase: complete the first setup wizard and connect data sources.

Shlink: use the generated `INITIAL_API_KEY` for Shlink CLI or API clients.

Wiki.js: create the initial admin account and configure storage/auth settings.

Invoice Ninja: complete browser setup, verify `APP_URL`, and configure SMTP before sending invoices.

Documenso: verify public URL settings, configure SMTP for signing flows, and review any production-specific signing settings.

Formbricks: complete setup, configure SMTP, review privacy and signup controls.

Authentik: use the generated bootstrap credentials, verify proxy settings, and configure email before relying on recovery flows.

Cal.com / Cal.diy: complex service. It may require migrations, app-specific secrets, OAuth credentials, email setup, and manual post-install checks.

## Helper Scripts

Check env state without printing secrets:

```bash
sudo ./deploy/check-envs.sh
```

Show which generated credential files exist, then ask before printing secrets:

```bash
sudo ./deploy/print-credentials.sh
```

Pull images and restart services without deleting volumes:

```bash
sudo ./deploy/update-services.sh
```

Create backup metadata and database dump notes:

```bash
sudo ./deploy/backup-services.sh
```

## Troubleshooting

```bash
docker ps
cd /opt/apps/<service>
docker compose logs --tail=80
sudo nginx -t
sudo systemctl reload nginx
curl -I http://127.0.0.1:<port>
```

For example:

```bash
curl -I http://127.0.0.1:3013
```
