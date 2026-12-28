#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

log() { echo "[args] $*"; }

log "the Dockerfile declares every build argument that compose hands over"
handed="$(docker compose config --format json | jq -r '.services[].build.args // {} | keys[]' | sort -u)"
declared="$(sed -nE 's/^ARG ([A-Za-z0-9_]+).*/\1/p' Dockerfile | sort -u)"
unread="$(comm -23 <(echo "${handed}") <(echo "${declared}"))"
if [[ -n "${unread}" ]]; then
  log "FAILED: no stage reads these:"
  echo "${unread}"
  exit 1
fi

log "OK"
