#!/bin/sh
# Start the rendered Compose stack from an empty data directory and check
# that it stays up, serves HTML, accepts an authenticated upload, and keeps
# that file across down/up.
# Usage: sudo sh scripts/test-runtime.sh x86_64|aarch64
set -eu

PLATFORM="${1:?platform x86_64 or aarch64}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
COMPOSE="${ROOT}/package/${PLATFORM}/docker-compose.yml"
DATA=/Volume1/DockerAppData/rustypaste
PROJECT="rustypaste-${PLATFORM}"

if [ ! -f "${COMPOSE}" ]; then
  echo "missing ${COMPOSE}; run make first" >&2
  exit 1
fi

docker compose -f "${COMPOSE}" -p "${PROJECT}" down --remove-orphans >/dev/null 2>&1 || true
rm -rf "${DATA}"
mkdir -p "${DATA}/config" "${DATA}/upload"
chown -R 1000:1000 "${DATA}"
chmod 750 "${DATA}" "${DATA}/config" "${DATA}/upload"

echo "---- up ${PLATFORM}"
docker compose -f "${COMPOSE}" -p "${PROJECT}" up -d
echo "---- wait 60s"
sleep 60

echo "---- docker ps"
docker ps --filter name=rustypaste --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'

fail=0
for name in rustypaste rustypaste-setup; do
  restarts="$(docker inspect -f '{{.RestartCount}}' "${name}")"
  status="$(docker inspect -f '{{.State.Status}}' "${name}")"
  health="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "${name}")"
  user="$(docker inspect -f '{{.Config.User}}' "${name}")"
  echo "${name} status=${status} health=${health} restarts=${restarts} user=${user}"
  if [ "${status}" != "running" ] || [ "${restarts}" != "0" ] || [ "${user}" != "1000:1000" ]; then
    echo "bad state for ${name}" >&2
    fail=1
  fi
done
setup_health="$(docker inspect -f '{{.State.Health.Status}}' rustypaste-setup)"
if [ "${setup_health}" != "healthy" ]; then
  echo "setup is not healthy" >&2
  fail=1
fi

python3 - << 'PY'
import pathlib, urllib.request
token = pathlib.Path("/Volume1/DockerAppData/rustypaste/config/auth_token").read_text(encoding="utf-8").strip()
cfg = pathlib.Path("/Volume1/DockerAppData/rustypaste/config/config.toml")
assert cfg.is_file() and cfg.stat().st_uid == 1000
assert pathlib.Path("/Volume1/DockerAppData/rustypaste/config/auth_token").stat().st_uid == 1000
assert len(token) >= 32
req = urllib.request.Request("http://127.0.0.1:18000/")
with urllib.request.urlopen(req, timeout=5) as res:
    body = res.read()
    ctype = res.headers.get("Content-Type", "")
    print(f"GET / {res.status} {ctype} {len(body)} bytes")
    assert res.status == 200
    assert "html" in ctype.lower()
    assert b"<html" in body.lower() or b"<!doctype html" in body.lower()
    assert b"<script" not in body.lower()
pathlib.Path("/tmp/rustypaste-upload.txt").write_text("tos-rustypaste-runtime\n", encoding="utf-8")
pathlib.Path("/tmp/rustypaste-token").write_text(token, encoding="utf-8")
print("landing page ok")
PY

TOKEN="$(cat /tmp/rustypaste-token)"
code="$(curl -sS -o /tmp/rustypaste-noauth.txt -w '%{http_code}' -F 'file=@/tmp/rustypaste-upload.txt' http://127.0.0.1:18000/)"
echo "unauthenticated upload HTTP ${code}"
if [ "${code}" != "401" ]; then
  echo "expected 401 without the token" >&2
  fail=1
fi
curl -fsS -H "Authorization: ${TOKEN}" -F 'file=@/tmp/rustypaste-upload.txt' http://127.0.0.1:18000/ > /tmp/rustypaste-link.txt
LINK="$(tr -d '\r' < /tmp/rustypaste-link.txt | head -n 1)"
echo "upload link ${LINK}"
curl -fsS -o /tmp/rustypaste-got.txt "${LINK}"
cmp /tmp/rustypaste-upload.txt /tmp/rustypaste-got.txt
echo "download matches"

echo "---- down / up"
docker compose -f "${COMPOSE}" -p "${PROJECT}" down
docker compose -f "${COMPOSE}" -p "${PROJECT}" up -d
sleep 8
curl -fsS -o /tmp/rustypaste-got2.txt "${LINK}"
cmp /tmp/rustypaste-upload.txt /tmp/rustypaste-got2.txt
echo "data survived down/up"
restarts="$(docker inspect -f '{{.RestartCount}}' rustypaste)"
echo "restarts after second up: ${restarts}"

if [ "${fail}" -ne 0 ]; then
  echo "runtime test failed" >&2
  exit 1
fi
echo "runtime test passed for ${PLATFORM}"
