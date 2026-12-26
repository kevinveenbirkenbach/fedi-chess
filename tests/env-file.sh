#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"

log() { echo "[env] $*"; }

checkout="$(mktemp -d)"
git clone -q "${root}" "${checkout}"
cd "${checkout}"

log "own settings in .env are nothing git offers to commit"
cp env.example .env
echo "APP_HMAC_SECRET=private-value" >>.env
changes="$(git status --porcelain)"
if [[ -n "${changes}" ]]; then
  log "FAILED: git offers the settings for a commit:"
  echo "${changes}"
  exit 1
fi

log "OK"
