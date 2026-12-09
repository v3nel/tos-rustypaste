#!/bin/sh
# Run on the TOS NAS as root, after Rustypaste is installed, before the first
# successful start. Writes config/config.toml (from examples/config.toml) with a
# random upload token. Does not print the token and never overwrites an existing
# file. Usage: sudo sh scripts/prepare-config.sh [/Volume1]
set -eu

VOL="${1:-/Volume1}"
HERE="$(cd "$(dirname "$0")" && pwd)"
BASE="${VOL}/DockerAppData/rustypaste"
CONF="${BASE}/config"
UPLOAD="${BASE}/upload"

install -d -o 1000 -g 1000 -m 750 "${CONF}"
install -d -o 1000 -g 1000 -m 750 "${UPLOAD}"

if [ -f "${CONF}/config.toml" ]; then
  echo "config.toml already exists; left unchanged: ${CONF}/config.toml"
else
  token="$(head -c 48 /dev/urandom | base64 | tr -d '/+=\n' | head -c 40)"
  sed "s/CHANGE_ME_TOKEN/${token}/" "${HERE}/../examples/config.toml" > "${CONF}/config.toml"
  chown 1000:1000 "${CONF}/config.toml"
  chmod 600 "${CONF}/config.toml"
  echo "created ${CONF}/config.toml (the upload token is in auth_tokens)"
fi

echo "Next: start Rustypaste from the App Center, then open http://<NAS-IP>:18000."
