#!/usr/bin/env bash
set -Eeuo pipefail

# SARG Desktop: install source checkout and host the latest Windows ZIP.
# Windows compilation happens on GitHub Actions; successful dev builds SCP the ZIP here.
REPO="durwinam/SARGdesktop"
BRANCH="${SARG_BRANCH:-dev}"
ROOT="${SARG_ROOT:-/opt/sargdesktop}"
WEBROOT="${SARG_WEBROOT:-/var/www/html/sarg}"
PORT="${SARG_DOWNLOAD_PORT:-8088}"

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

echo "Source checkout ready at $ROOT/source"
if [[ -f "$WEBROOT/SARG-Windows-x64.zip" ]]; then
  echo "Existing Windows ZIP found; a new successful GitHub Actions build will replace it."
else
  echo "No Windows ZIP yet. After configuring GitHub Actions VPS secrets, a successful dev build will upload it here."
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
echo "ZIP link (after successful build): http://$IP:$PORT/SARG-Windows-x64.zip"
