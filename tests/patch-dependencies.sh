#!/usr/bin/env bash
set -euo pipefail

tests="$(cd "$(dirname "$0")" && pwd)"
script="${tests}/../patch-dependencies.sh"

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

releases="$(mktemp -d)"

release() {
  local name="$1" version="$2" age="$3" dependency="${4:-}" folder manifest
  folder="$(mktemp -d)"
  manifest="{\"name\":\"${name}\",\"version\":\"${version}\""
  if [[ -n "${dependency}" ]]; then
    manifest+=",\"dependencies\":{\"${dependency%@*}\":\"${dependency##*@}\"}"
  fi
  echo "${manifest}}" >"${folder}/package.json"
  npm pack --silent --pack-destination "${releases}" "${folder}" >/dev/null
  echo "${name} ${version} ${age} ${dependency}" >>"${releases}/releases"
}

local_project() {
  cd "$(mktemp -d)"
  npm init -y >/dev/null
  echo 'min-release-age=7' >.npmrc
  npm install --silent --no-audit "$@"
}

release blocked 1.0.0 400
release blocked 1.0.1 2
release @scope/blocked 1.0.0 400
release @scope/blocked 1.0.1 2
release aged 1.0.0 400
release aged 1.0.1 100
release aged 1.0.2 2
release parent 1.0.0 400 helper@^1.0.0
release parent 1.0.1 2 helper@^1.0.1
release helper 1.0.0 400
release helper 1.0.1 1
printf '%s <1.0.1\n' blocked @scope/blocked aged parent >"${releases}/advisories"

node "${tests}/registry.mjs" "${releases}" >"${releases}/port" &
server=$!
trap 'kill "${server}"' EXIT
for _ in $(seq 100); do
  if [[ -s "${releases}/port" ]]; then break; fi
  sleep 0.1
done
npm_config_registry="http://127.0.0.1:$(cat "${releases}/port")/"
export npm_config_registry

log "blocked fixes are installed, an old enough fix stays at its older release"
local_project aged@1.0.0 blocked@1.0.0 @scope/blocked@1.0.0
sh "${script}"
npm ls blocked@1.0.1
npm ls @scope/blocked@1.0.1
npm ls aged@1.0.1

log "a young release that is no fix stops the build"
local_project parent@1.0.0
errors="$(mktemp)"
if sh "${script}" 2>"${errors}"; then
  log "FAILED: the step passed and installed:"
  npm ls --all
  exit 1
fi
cat "${errors}"
grep -q 'No matching version found for helper@^1.0.1' "${errors}"
npm ls helper@1.0.0

log "OK"
