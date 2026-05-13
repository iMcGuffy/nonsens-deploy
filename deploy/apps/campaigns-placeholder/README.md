# campaigns.nonsens.io placeholder

This is a minimal Next.js placeholder for `campaigns.nonsens.io`.

On the VPS, the installer copies it to:

```bash
/opt/apps/campaigns-placeholder
```

Start it with PM2:

```bash
cd /opt/apps/campaigns-placeholder
npm install
npm run build
pm2 start npm --name nonsens-campaigns -- start
pm2 save
```

Nginx proxies `campaigns.nonsens.io` to `http://127.0.0.1:3019`.

