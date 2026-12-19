#!/usr/bin/env bash
set -Eeuo pipefail

# SARG Desktop: VPS downloads source from GitHub and hosts latest Windows build.
# Windows compilation is done by the repository's GitHub Actions workflow.
REPO="durwinam/SARGdesktop"
BRANCH="${SARG_BRANCH:-dev}"
ROOT="${SARG_ROOT:-/opt/sargdesktop}"
WEBROOT="${SARG_WEBROOT:-/var/www/html/sarg}"
PORT="${SARG_DOWNLOAD_PORT:-8088}"
ZIP_URL="https://github.com/durwinam/SARGdesktop/releases/download/windows-test/SARG-Windows-x64.zip"

[[ $EUID -eq 0 ]] || { echo "Run as root: sudo bash $0"; exit 1; }
command -v apt-get >/dev/null || { echo "Ubuntu/Debian required"; exit 1; }
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y git curl unzip nginx

mkdir -p "$ROOT" "$WEBROOT"
if [[ -d "$ROOT/source/.git" ]]; then
  git -C "$ROOT/source" fetch origin "$BRANCH"
  git -C "$ROOT/source" reset --hard "origin/$BRANCH"
else
  git clone --depth 1 --branch "$BRANCH" "https://github.com/$REPO.git" "$ROOT/source"
fi

echo "Fetched source at $ROOT/source"
echo "Fetching latest Windows x64 build from GitHub release..."
if curl -fL --retry 3 "$ZIP_URL" -o "$WEBROOT/SARG-Windows-x64.zip"; then
  unzip -oq "$WEBROOT/SARG-Windows-x64.zip" -d "$WEBROOT/extracted"
  if [[ -f "$WEBROOT/extracted/Telegram.exe" ]]; then
    cp "$WEBROOT/extracted/Telegram.exe" "$WEBROOT/SARG.exe"
    echo "EXE copied to $WEBROOT/SARG.exe"
  else
    echo "ZIP downloaded, but Telegram.exe not found inside. Check artifact layout."
  fi
else
  echo "No published windows-test release found yet."
  echo "First push code to dev and let GitHub Actions complete a Windows build/release."
  echo "Then rerun this script to fetch and serve it."
fi

cat > /etc/nginx/sites-available/sarg-download <<NGINX
server {
    listen $PORT;
    server_name _;
    root $WEBROOT;
    index index.html;
    location / {
        autoindex on;
        try_files \$uri \$uri/ =404;
    }
}
NGINX
ln -sf /etc/nginx/sites-available/sarg-download /etc/nginx/sites-enabled/sarg-download
nginx -t
systemctl enable --now nginx
systemctl reload nginx

IP="$(hostname -I | awk '{print $1}')"
echo
echo "Download directory: $WEBROOT"
echo "Browse files: http://$IP:$PORT/"
echo "EXE link (once present): http://$IP:$PORT/SARG.exe"
echo "ZIP link: http://$IP:$PORT/SARG-Windows-x64.zip"
