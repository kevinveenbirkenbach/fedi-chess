#!/usr/bin/env bash
set -euo pipefail

gate="$(cd "$(dirname "$0")/.." && pwd)/scan-gate.sh"

log() { echo "[gate] $*"; }

installed() {
  local folder
  folder="$(mktemp -d)"
  mkdir -p "${folder}/node_modules/$1"
  echo "{\"name\":\"$1\",\"version\":\"$2\"}" >"${folder}/node_modules/$1/package.json"
  echo "${folder}"
}

findings="$(mktemp)"

log "a critical finding with a fix is red"
status=0
sh "${gate}" rootfs "$(installed minimist 1.2.5)" >"${findings}" || status=$?
cat "${findings}"
test "${status}" -eq 1
grep -q 'CVE-2021-44906' "${findings}"

log "a critical finding without a fix stays green"
unfixed="$(installed flatmap-stream 0.1.1)"
status=0
trivy rootfs --scanners vuln --severity CRITICAL --no-progress --exit-code 9 "${unfixed}" >/dev/null || status=$?
test "${status}" -eq 9
sh "${gate}" rootfs "${unfixed}"

log "a high finding with a fix stays green"
high="$(installed ansi-regex 5.0.0)"
status=0
trivy rootfs --scanners vuln --severity HIGH --ignore-unfixed --no-progress --exit-code 9 "${high}" >/dev/null || status=$?
test "${status}" -eq 9
sh "${gate}" rootfs "${high}"

log "OK"
