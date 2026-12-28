#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

export COMPOSE_PROJECT_NAME="fedi-chess-health-$$"
export CHESS_NAME="${COMPOSE_PROJECT_NAME}"
export COMPOSE_FILE="compose.yml:tests/slow-init/compose.yml"

log() { echo "[health] $*"; }

cleanup() { docker compose down -v; }
trap cleanup EXIT

log "the first start of the database stands still inside its initialisation"
docker compose up -d postgres
container="$(docker compose ps -q postgres)"
deadline=$(( $(date +%s) + 60 ))
until docker exec "${container}" test -e /tmp/init-runs; do
  if (( $(date +%s) >= deadline )); then
    log "FAILED: the initialisation did not start"
    docker compose logs postgres
    exit 1
  fi
  sleep 0.5
done

log "the health check does not take it for ready"
check="$(docker inspect -f '{{index .Config.Healthcheck.Test 1}}' "${container}")"
if docker exec "${container}" sh -c "${check}"; then
  log "FAILED: the database counts as healthy before other containers can reach it"
  exit 1
fi

log "it is healthy once the initialisation ended"
docker exec "${container}" touch /tmp/init-may-end
docker compose up -d --wait postgres

log "OK"
