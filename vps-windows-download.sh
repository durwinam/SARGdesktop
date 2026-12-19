#!/usr/bin/env bash
set -Eeuo pipefail

# SARG Desktop: VPS downloads source from GitHub and hosts latest Windows build.
# Windows compilation is done by the repository's GitHub Actions workflow.
REPO="durwinam/SARGdesktop"
BRANCH="${SARG_BRANCH:-dev}"
ROOT="${SARG_ROOT:-/opt/sargdesktop}"
WEBROOT="${SARG_WEBROOT:-/var/www/html/sarg}"
PORT="${SARG_DOWNLOAD_PORT:-8088}"
# The Windows ZIP is deployed directly by GitHub Actions over SSH; no Release/tag URL.

echo "Fetched source at $ROOT/source"
echo "Windows ZIP will be uploaded automatically by GitHub Actions after a successful dev build."
if [[ -f "$WEBROOT/SARG-Windows-x64.zip" ]]; then
  echo "Existing ZIP found; keeping it until a new successful build deploys."
else
  echo "No Windows ZIP present yet. Configure GitHub Actions VPS secrets and trigger a successful build."
fi
