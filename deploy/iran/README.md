# SARG on an Iran VPS (Docker-free)

This installation path does not use Docker, Docker Hub, Snap, or a container registry. It runs the SARG Economy API directly under systemd and places Nginx in front of it.

## Network reality
A domestic VPS cannot be guaranteed to reach every foreign Git host, package index, or Telegram endpoint. This setup removes Docker as a dependency but cannot bypass upstream filtering or guarantee MTProto connectivity. Use approved, reachable mirrors or an internal artifact cache; preserve TLS verification and verify checksums. Do not silently replace TLS with insecure HTTP.

## Requirements
- Ubuntu 22.04/24.04 or compatible Debian
- Python 3.11+
- Nginx
- A domain pointed at the server
- A strong admin/client token

## Install API
```bash
sudo apt-get update
sudo apt-get install -y python3 python3-venv python3-pip nginx
sudo useradd --system --home /opt/sarg --shell /usr/sbin/nologin sarg 2>/dev/null || true
sudo mkdir -p /opt/sarg
sudo chown sarg:sarg /opt/sarg
```
Copy the repository's `sarg-backend` directory to `/opt/sarg/backend`, then:
```bash
sudo -u sarg python3 -m venv /opt/sarg/venv
sudo -u sarg /opt/sarg/venv/bin/pip install --upgrade pip
sudo -u sarg /opt/sarg/venv/bin/pip install -r /opt/sarg/backend/requirements.txt
sudo install -o sarg -g sarg -m 600 /opt/sarg/backend/.env.example /opt/sarg/.env
```
Edit `/opt/sarg/.env` and set unique random secrets. Never use the example secrets.

Create `/etc/systemd/system/sarg-economy.service`:
```ini
[Unit]
Description=SARG Economy API
After=network.target

[Service]
Type=simple
User=sarg
Group=sarg
WorkingDirectory=/opt/sarg/backend
EnvironmentFile=/opt/sarg/.env
Environment=PYTHONPATH=/opt/sarg/backend
ExecStart=/opt/sarg/venv/bin/uvicorn app.main:app --host 127.0.0.1 --port 8787
Restart=on-failure
RestartSec=3
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=/opt/sarg/backend/data

[Install]
WantedBy=multi-user.target
```

Then:
```bash
sudo systemctl daemon-reload
sudo systemctl enable --now sarg-economy
sudo systemctl status sarg-economy
curl -fsS http://127.0.0.1:8787/healthz
```

Configure Nginx to proxy HTTPS traffic to 127.0.0.1:8787. Expose only 80/443; keep 8787 private. Configure TLS with a certificate provider reachable from your VPS or provision certificates through your approved process.

## Package mirrors
For constrained networks, set pip's index URL to a trusted mirror you control or an approved regional mirror:
```bash
PIP_INDEX_URL=https://YOUR-TRUSTED-MIRROR/simple
```
Do not commit mirror credentials or private CA keys. Mirror availability and correctness must be tested from the actual VPS before deployment.

## Desktop build note
Telegram Desktop Linux build uses CMake/Ninja and many git submodules. It is not a server daemon and does not need Docker to run. The build host must be able to fetch all submodules and Qt/toolchain dependencies. On restricted networks, prepare a verified dependency cache or mirror, then build natively. This repo's upstream build script and toolchain instructions must still be followed and tested on the target Ubuntu release.

## Operational warnings
- SQLite is suitable for a single API instance only. Back up `data/sarg.sqlite3` securely.
- Before scaling to multiple instances, migrate to PostgreSQL and use a migration framework.
- The example top-up API is a ledger foundation, not a payment gateway integration.
- A secure Telegram bot webhook/worker and real receipt verification still need to be configured; do not auto-credit on receipt upload.
- Per-user authentication must be issued by trusted SARG identity/auth infrastructure. The bootstrap static client token is for initial integration testing only.
