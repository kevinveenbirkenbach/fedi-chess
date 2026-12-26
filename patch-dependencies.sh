#!/bin/sh
set -eu

errors="$(mktemp)"
status=0

npm prune --omit=dev
npm audit fix --omit=dev --audit-level=none 2>"${errors}" || status=$?
cat "${errors}" >&2

if [ "${status}" -ne 0 ]; then
  grep -q 'release-age cutoff' "${errors}"
  npm audit fix --omit=dev --audit-level=none --min-release-age=0
fi
