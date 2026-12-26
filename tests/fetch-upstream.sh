#!/usr/bin/env bash
set -euo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/fetch-upstream.sh"

log() { echo "[fetch] $*"; }

upstream="$(mktemp -d)"
git init -q -b main "${upstream}"

release() {
  echo "$1" >"${upstream}/release"
  git -C "${upstream}" add release
  git -C "${upstream}" -c user.name=upstream -c user.email=upstream@localhost commit -q -m "$1"
  git -C "${upstream}" rev-parse HEAD
}

pinned="$(release one)"
release two >/dev/null

log "the fixed commit is checked out although main has moved on"
cd "$(mktemp -d)"
sh "${script}" "file://${upstream}" "${pinned}"
test "$(cat release)" = one

log "a branch name is refused"
cd "$(mktemp -d)"
if sh "${script}" "file://${upstream}" main; then
  log "FAILED: the step accepted a branch that can move"
  exit 1
fi

log "OK"
