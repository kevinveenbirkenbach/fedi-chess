#!/usr/bin/env bash
set -euo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/patch-dependencies.sh"

log() { echo "[patch] $*"; }

vulnerable_project() {
  cd "$(mktemp -d)"
  npm init -y >/dev/null
  npm install --silent --no-audit minimist@1.2.5
  echo "min-release-age=$(( ($(date +%s) - $(date -d "$1" +%s)) / 86400 ))" > .npmrc
}

export npm_config_fetch_retries=0

log "an unreachable registry stops the build at the first attempt"
vulnerable_project 2021-01-01
errors="$(mktemp)"
if npm_config_registry=http://127.0.0.1:9/ sh "${script}" 2>"${errors}"; then
  log "FAILED: the step passed without asking the registry"
  exit 1
fi
cat "${errors}"
test "$(grep -c 'audit endpoint returned an error' "${errors}")" -eq 1

log "a fix younger than the release-age cutoff is installed"
sh "${script}"
npm audit --omit=dev

log "a fix older than the cutoff is preferred to younger releases"
vulnerable_project 2022-06-01
sh "${script}"
npm ls minimist@1.2.6

log "OK"
