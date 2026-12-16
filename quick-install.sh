#!/usr/bin/env bash
set -Eeuo pipefail

# SARG Desktop quick HTTP/IP test installer.
# Downloads the complete source archive from GitHub and installs only the
# development Economy API. This is NOT a production deployment.

REPO="durwinam/SARGdesktop"
REF="${SARG_REF:-dev}"
ROOT="${SARG_INSTALL_ROOT:-/opt/sargdesktop}"
PORT="${SARG_PORT:-8787}"
BIND="0.0.0.0"

if [[ $EUID -ne 0 ]]; then
  echo "Run as root, e.g. curl ... | sudo bash -s -- --test-http"
  exit 1
fi

if [[ "${1:-}" != "--test-http" ]]; then
  echo "Usage: $0 --test-http [--port 8787]"
  echo "This installer deliberately requires --test-http because it exposes plain HTTP."
  exit 2
fi
shift
while [[ $# -gt 0 ]]; do
  case "$1" in
    --port) PORT="${2:?Missing port}"; shift 2 ;;
    *) echo "Unknown option: $1"; exit 2 ;;
  esac
done
if ! [[ "$PORT" =~ ^[0-9]+$ ]] || (( PORT < 1024 || PORT > 65535 )); then
  echo "Port must be between 1024 and 65535."; exit 2
fi

command -v apt-get >/dev/null || { echo "This quick installer currently supports Debian/Ubuntu."; exit 1; }
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y ca-certificates curl tar python3 python3-venv python3-pip

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
ARCHIVE="$TMP/source.tar.gz"
URL="https://codeload.github.com/$REPO/tar.gz/refs/heads/$REF"
echo "[1/5] Downloading complete SARG Desktop source ($REF)..."
curl --fail --location --retry 3 --connect-timeout 20 "$URL" -o "$ARCHIVE"
mkdir -p "$ROOT/source"
tar -xzf "$ARCHIVE" -C "$ROOT/source" --strip-components=1
[[ -f "$ROOT/source/sarg-backend/requirements.txt" ]] || { echo "Downloaded archive does not contain sarg-backend."; exit 1; }

echo "[2/5] Creating isolated Python environment..."
id sarg >/dev/null 2>&1 || useradd --system --home "$ROOT" --shell /usr/sbin/nologin sarg
install -d -o sarg -g sarg "$ROOT" "$ROOT/backend" "$ROOT/data"
cp -a "$ROOT/source/sarg-backend/." "$ROOT/backend/"
chown -R sarg:sarg "$ROOT/backend" "$ROOT/data"
python3 -m venv "$ROOT/venv"
"$ROOT/venv/bin/pip" install --disable-pip-version-check --upgrade pip
"$ROOT/venv/bin/pip" install --disable-pip-version-check -r "$ROOT/backend/requirements.txt"

echo "[3/5] Generating test-only credentials..."
if [[ ! -f "$ROOT/.env" ]]; then
  ADMIN_TOKEN="$(python3 -c 'import secrets; print(secrets.token_urlsafe(48))')"
  CLIENT_TOKEN="$(python3 -c 'import secrets; print(secrets.token_urlsafe(48))')"
  WEBHOOK_TOKEN="$(python3 -c 'import secrets; print(secrets.token_urlsafe(48))')"
  cat > "$ROOT/.env" <<EOF
SARG_HOST=$BIND
SARG_PORT=$PORT
SARG_DATABASE_PATH=$ROOT/data/sarg.sqlite3
SARG_ADMIN_TOKEN=$ADMIN_TOKEN
SARG_CLIENT_TOKEN=$CLIENT_TOKEN
SARG_BOT_WEBHOOK_SECRET=$WEBHOOK_TOKEN
SARG_DEFAULT_CURRENCY=IRR
SARG_DEFAULT_STAR_PRICE_MINOR=1000
SARG_DEFAULT_MIN_TOPUP=10000
EOF
  chmod 600 "$ROOT/.env"
  chown sarg:sarg "$ROOT/.env"
fi

echo "[4/5] Installing systemd service (HTTP test mode)..."
cat > /etc/systemd/system/sarg-economy.service <<EOF
[Unit]
Description=SARG Economy API (HTTP test mode)
After=network.target
[Service]
Type=simple
User=sarg
Group=sarg
WorkingDirectory=$ROOT/backend
EnvironmentFile=$ROOT/.env
Environment=PYTHONPATH=$ROOT/backend
ExecStart=$ROOT/venv/bin/uvicorn app.main:app --host $BIND --port $PORT
Restart=on-failure
RestartSec=3
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=$ROOT/data
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now sarg-economy

echo "[5/5] Checking API..."
for i in {1..20}; do
  if curl --silent --fail "http://127.0.0.1:$PORT/healthz" >/dev/null; then break; fi
  sleep 1
done
curl --fail "http://127.0.0.1:$PORT/healthz"
IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
echo
echo "SARG source: $ROOT/source"
echo "Backend:     $ROOT/backend"
echo "Local test:  http://127.0.0.1:$PORT/docs"
if [[ -n "$IP" ]]; then echo "IP test:     http://$IP:$PORT/docs"; fi
echo "Health:      http://SERVER_IP:$PORT/healthz"
echo
echo "If your firewall is enabled, allow TCP/$PORT yourself (e.g. ufw allow $PORT/tcp)."
echo "WARNING: plain HTTP + public bind is ONLY for temporary testing. Do not send real credentials/payments."
echo "Prototype warning: shared client token and client-supplied user_id are not production authentication."
echo "Service logs: journalctl -u sarg-economy -f"
