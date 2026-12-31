#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

export COMPOSE_PROJECT_NAME="fedi-chess-standing-$$"
export CHESS_NAME="${COMPOSE_PROJECT_NAME}"
volume="${COMPOSE_PROJECT_NAME}_postgres_data"
running_port=15081
if [[ "${E2E_PORT:-}" == "${running_port}" ]]; then
  running_port=15080
fi

log() { echo "[volumes] $*"; }

running() {
  COMPOSE_PROJECT_NAME="fedi-chess-running-$$" \
    CHESS_NAME="fedi-chess-running-$$" \
    CHESS_HTTP_PORT="${running_port}" \
    docker compose "$@"
}

cleanup() {
  set +e
  running down -v
  docker compose down -v
}
trap cleanup EXIT

log "a stopped stack of this folder keeps its data in a volume"
docker compose up -d --wait postgres
docker compose down
docker volume inspect "${volume}" >/dev/null

log "another stack of this folder runs"
running up -d --wait
containers="$(running ps -q --status running)"

log "the E2E test runs in the same folder"
bash tests/e2e.sh

log "the volume of the stopped stack is still there"
docker volume inspect "${volume}" >/dev/null

log "the running stack still runs with the same containers"
[[ "$(running ps -q --status running)" == "${containers}" ]]

log "OK"
