#!/bin/sh
# Show where Rustypaste keeps its upload token. The setup container creates
# config.toml and auth_token on first start. This script does not write or
# replace those files, and it does not print the token unless the file exists
# and you run it as someone who can read mode 600.
# Usage: sh scripts/prepare-config.sh [/Volume1]
set -eu

VOL="${1:-/Volume1}"
BASE="${VOL}/DockerAppData/rustypaste"
CFG="${BASE}/config/config.toml"
TOK="${BASE}/config/auth_token"

echo "Application data: ${BASE}"
echo "Configuration:    ${CFG}"
echo "Upload token:     ${TOK} (mode 600, owner 1000)"
echo "Uploads:          ${BASE}/upload"
echo "Web interface:    http://<NAS-IP>:18000"

if [ -f "${TOK}" ]; then
  echo "Upload token value:"
  cat "${TOK}"
else
  echo "The token is not there yet. Start Rustypaste from the App Center, then read ${TOK}."
fi
