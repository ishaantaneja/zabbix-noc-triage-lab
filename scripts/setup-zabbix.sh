#!/usr/bin/env bash
# Run on the Docker host.
# Clones the official zabbix/zabbix-docker repo at the tag pinned in .env
# (ZBX_REPO_TAG) and starts its default MySQL compose stack.
# The compose files are upstream Zabbix files. Nothing from them is stored in this repo.
#
# Usage:
#   scripts/setup-zabbix.sh           clone the pinned tag, then stop so you can change DB passwords
#   scripts/setup-zabbix.sh --start   start the stack (after the passwords are changed)
#   scripts/setup-zabbix.sh --down    stop the stack and remove its named volumes
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM_URL="https://github.com/zabbix/zabbix-docker"
UPSTREAM_DIR="${REPO_ROOT}/zabbix-docker"
MODE="${1:-clone}"

# Only these four upstream services are started. They are the default (no-profile)
# services of the MySQL compose: database, schema init, server and nginx web UI.
# Listing them keeps proxies, agents, extra frontends and test tools out of the lab.
ZABBIX_SERVICES=(mysql-server server-db-init zabbix-server zabbix-web-nginx-mysql)

if [[ ! -f "${REPO_ROOT}/.env" ]]; then
  echo "Missing ${REPO_ROOT}/.env. Copy .env.example to .env and fill it in first." >&2
  exit 1
fi

set -a
# shellcheck disable=SC1091
source "${REPO_ROOT}/.env"
set +a

: "${ZBX_REPO_TAG:?Set ZBX_REPO_TAG in .env}"
: "${ZABBIX_WEB_PORT:?Set ZABBIX_WEB_PORT in .env}"

for cmd in git docker; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Required command not found: $cmd" >&2; exit 1; }
done
docker compose version >/dev/null 2>&1 || { echo "Docker Compose v2 is required (upstream asks for 2.24.0 or newer)." >&2; exit 1; }

compose() {
  # Images follow the pinned tag instead of the moving "7.0-latest" default.
  ( cd "$UPSTREAM_DIR" && \
    ZBX_IMAGE_TAG="alpine-${ZBX_REPO_TAG}" \
    ZABBIX_WEB_NGINX_HTTP_PORT="${ZABBIX_WEB_PORT}" \
    ZABBIX_WEB_NGINX_HTTPS_PORT=8443 \
    docker compose -f compose.yaml "$@" )
}

case "$MODE" in
  clone)
    if [[ -d "$UPSTREAM_DIR" ]]; then
      current="$(git -C "$UPSTREAM_DIR" describe --tags --exact-match 2>/dev/null || echo unknown)"
      echo "zabbix-docker/ already exists (tag: ${current}). Not cloning again."
    else
      git clone --depth 1 --branch "$ZBX_REPO_TAG" "$UPSTREAM_URL" "$UPSTREAM_DIR"
    fi
    cat <<MSG

Cloned upstream zabbix-docker at tag ${ZBX_REPO_TAG} into ./zabbix-docker

Before the first start, change the database credentials. The upstream compose
reads them as Docker secrets from these files:
  zabbix-docker/env_vars/.MYSQL_USER
  zabbix-docker/env_vars/.MYSQL_PASSWORD
  zabbix-docker/env_vars/.MYSQL_ROOT_PASSWORD
Put a new strong value in .MYSQL_PASSWORD and .MYSQL_ROOT_PASSWORD (one line, no quotes).
Read the upstream README in zabbix-docker/ for anything else it asks for.
These files stay inside zabbix-docker/, which is git-ignored here.

Then run: scripts/setup-zabbix.sh --start
MSG
    ;;
  --start)
    [[ -d "$UPSTREAM_DIR" ]] || { echo "Run scripts/setup-zabbix.sh first to clone the upstream repo." >&2; exit 1; }
    compose up -d "${ZABBIX_SERVICES[@]}"
    compose ps -a
    cat <<MSG

Zabbix web UI (give it a few minutes on first start):
  http://localhost:${ZABBIX_WEB_PORT}/
Zabbix server listens for agents on port 10051 of this host.
Sign in with the default frontend account from the Zabbix documentation and change its password straight away.
MSG
    ;;
  --down)
    [[ -d "$UPSTREAM_DIR" ]] || { echo "Nothing to stop: zabbix-docker/ not found." >&2; exit 1; }
    compose down -v
    cat <<MSG

Containers stopped and named volumes removed.
Database files live in zabbix-docker/zbx_env (a bind mount, owned by root).
To wipe them, delete that folder yourself, for example: sudo rm -r "${UPSTREAM_DIR}/zbx_env"
MSG
    ;;
  *)
    echo "Usage: $0 [--start|--down]" >&2
    exit 2
    ;;
esac
