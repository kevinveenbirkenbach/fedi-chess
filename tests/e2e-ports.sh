#!/usr/bin/env bash
set -euo pipefail

tests="$(cd "$(dirname "$0")" && pwd)"
started="$(mktemp)"
trap 'rm -f "${started}"' EXIT

log() { echo "[ports] $*"; }

for port in 15080 15081 15082; do
  log "the volume test runs both stacks on ports of their own with E2E_PORT=${port}"
  : >"${started}"
  env -u CHESS_HTTP_PORT -u COMPOSE \
    STARTED="${started}" E2E_PORT="${port}" PATH="${tests}/no-docker:${PATH}" \
    bash "${tests}/e2e-keeps-volumes.sh" >/dev/null
  mapfile -t ports <"${started}"
  if [[ "${#ports[@]}" -ne 2 || "${ports[1]}" != "${port}" || "${ports[0]}" == "${ports[1]}" ]]; then
    log "FAILED: the stacks asked for these ports: ${ports[*]}"
    exit 1
  fi
done

log "OK"
