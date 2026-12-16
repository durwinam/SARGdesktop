#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="${1:-/opt/sarg}"
BACKEND_SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../sarg-backend" && pwd)"
if [[ $EUID -ne 0 ]]; then echo "Run with sudo: $0 [/opt/sarg]"; exit 1; fi
apt-get update
apt-get install -y python3 python3-venv python3-pip
id sarg >/dev/null 2>&1 || useradd --system --home "$ROOT" --shell /usr/sbin/nologin sarg
install -d -o sarg -g sarg "$ROOT/backend" "$ROOT"
cp -a "$BACKEND_SRC/." "$ROOT/backend/"
chown -R sarg:sarg "$ROOT/backend"
sudo -u sarg python3 -m venv "$ROOT/venv"
sudo -u sarg "$ROOT/venv/bin/pip" install --upgrade pip
sudo -u sarg "$ROOT/venv/bin/pip" install -r "$ROOT/backend/requirements.txt"
if [[ ! -f "$ROOT/.env" ]]; then
  install -o sarg -g sarg -m 600 "$ROOT/backend/.env.example" "$ROOT/.env"
  echo "IMPORTANT: edit $ROOT/.env and replace all secrets before exposing the API."
fi
cat >/etc/systemd/system/sarg-economy.service <<EOF
[Unit]
Description=SARG Economy API
After=network.target
[Service]
Type=simple
User=sarg
Group=sarg
WorkingDirectory=$ROOT/backend
EnvironmentFile=$ROOT/.env
Environment=PYTHONPATH=$ROOT/backend
ExecStart=$ROOT/venv/bin/uvicorn app.main:app --host 127.0.0.1 --port 8787
Restart=on-failure
RestartSec=3
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=$ROOT/backend/data
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now sarg-economy
systemctl --no-pager --full status sarg-economy || true
echo "SARG Economy installed. Configure secrets in $ROOT/.env and set up HTTPS reverse proxy."
