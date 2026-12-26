#!/bin/sh
set -eu

errors="$(mktemp)"
status=0

npm prune --omit=dev
npm audit fix --omit=dev --audit-level=none 2>"${errors}" || status=$?
cat "${errors}" >&2

if [ "${status}" -ne 0 ]; then
  blocked="$(sed -n 's/^.* a fix is newer than the release-age cutoff: \(.*\)\.$/\1/p' "${errors}")"
  test -n "${blocked}"
  printf '%s\n' "${blocked}" | tr -d ' ' | tr ',' '\n' | sed 's/^/--min-release-age-exclude=/' |
    xargs npm audit fix --omit=dev --audit-level=none
fi
