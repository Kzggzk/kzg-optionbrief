# OptionBrief Backend Proxy (`optionbrief_proxy.py`)

Zero-dependency Python 3.12 standard-library caching relay for **OptionBrief (KZG Option House · 期权简报)** designed to run on the Singapore host (`43.134.188.233`) behind Nginx or Caddy HTTPS termination.

## Why Use the Relay

- Keeps `MASSIVE_API_KEY` strictly on the server (loaded from a `0600` systemd `EnvironmentFile`, never embedded in the iOS binary or logged).
- Shields the upstream Massive.com / Polygon.io quota using single-flight TTL caching and per-IP token-bucket rate limiting.
- Automatically fails over from `https://api.massive.com` to `https://api.polygon.io`.
- Validates every ticker symbol against `^[A-Z0-9.\-]{1,10}$` to prevent SSRF or path traversal.

## Endpoints

| Method & Path | Upstream Massive Endpoint | Cache TTL | Notes |
| --- | --- | --- | --- |
| `GET /health` | Local only | `0s` | Service status, `upstream_configured` bool, cache & limiter stats (never exposes key). |
| `GET /v1/market-status` | `/v1/marketstatus/now` | `30s` | Live US market open/closed/extended-hours state. |
| `GET /v1/options/chain/{symbol}` | `/v3/snapshot/options/{symbol}?limit=250` | `60s` | Cleaned chain contracts, Greeks, IV, notional, C/P & LEAP ratios, top contract. |
| `GET /v1/options/session-summary?symbols=SPY,QQQ,...` | Batched `/v3/snapshot/options/{symbol}` | `120s` | Up to 30 validated tickers fetched concurrently (6 workers), aggregated into session totals & top contracts. |
| `GET /v1/stocks/aggs/{symbol}` | `/v2/aggs/ticker/{symbol}/range/{m}/{span}/{from}/{to}` | `300s` | Historical OHLCV bars (`from`, `to`, `multiplier`, `timespan`, `adjusted`, `limit`). |

## Environment Variables

Store secrets in `/etc/optionbrief-proxy.env` with permissions `0600` owned by `root:optionbrief` (or service user):

```bash
MASSIVE_API_KEY=your_live_massive_api_key_here
PROXY_HOST=127.0.0.1
PROXY_PORT=8787
UPSTREAM_TIMEOUT_SECONDS=15
RATE_LIMIT_RPS=4
RATE_LIMIT_BURST=24
CACHE_MAX_ENTRIES=1024
TRUST_PROXY_HEADERS=1
# Optional client token if you want to gate access via X-OptionBrief-Token:
# PROXY_CLIENT_TOKEN=
```

## Quick Setup on Singapore Server (`43.134.188.233`)

```bash
# 1. Create dedicated unprivileged user & install script
sudo useradd --system --no-create-home --shell /usr/sbin/nologin optionbrief || true
sudo install -d -m 0755 /opt/optionbrief-proxy
sudo install -m 0755 optionbrief_proxy.py /opt/optionbrief-proxy/optionbrief_proxy.py

# 2. Create 0600 environment file (NEVER commit this file to git)
sudo tee /etc/optionbrief-proxy.env >/dev/null <<'EOF'
MASSIVE_API_KEY=REPLACE_WITH_YOUR_MASSIVE_KEY
PROXY_HOST=127.0.0.1
PROXY_PORT=8787
UPSTREAM_TIMEOUT_SECONDS=15
RATE_LIMIT_RPS=4
RATE_LIMIT_BURST=24
TRUST_PROXY_HEADERS=1
EOF
sudo chown root:optionbrief /etc/optionbrief-proxy.env
sudo chmod 0640 /etc/optionbrief-proxy.env
```

## Systemd Service Unit (`/etc/systemd/system/optionbrief-proxy.service`)

```ini
[Unit]
Description=OptionBrief Massive.com Caching Relay Proxy
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=optionbrief
Group=optionbrief
WorkingDirectory=/opt/optionbrief-proxy
EnvironmentFile=/etc/optionbrief-proxy.env
ExecStart=/usr/bin/python3 /opt/optionbrief-proxy/optionbrief_proxy.py
Restart=on-failure
RestartSec=3

# Hardening
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ProtectKernelTunables=true
ProtectKernelModules=true
ProtectControlGroups=true
RestrictRealtime=true
MemoryMax=256M
CPUQuota=100%

[Install]
WantedBy=multi-user.target
```

Enable and start:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now optionbrief-proxy.service
sudo systemctl status optionbrief-proxy.service --no-pager
curl -sS http://127.0.0.1:8787/health | python3 -m json.tool
```

## Nginx HTTPS Reverse Proxy Snippet

```nginx
server {
    listen 443 ssl http2;
    server_name api.optionbrief.yourdomain.com;

    # TLS certificates managed by certbot / acme.sh
    ssl_certificate     /etc/letsencrypt/live/api.optionbrief.yourdomain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/api.optionbrief.yourdomain.com/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:8787;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_connect_timeout 5s;
        proxy_read_timeout 25s;
    }
}
```

## Local Verification

```bash
python3 -m py_compile optionbrief_proxy.py
MASSIVE_API_KEY="" PROXY_PORT=8787 python3 optionbrief_proxy.py
# In another terminal:
curl -sS http://127.0.0.1:8787/health
```
