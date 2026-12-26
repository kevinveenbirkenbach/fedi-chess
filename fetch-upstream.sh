#!/bin/sh
set -eu

url="$1"
commit="$2"

git init -q .
git fetch -q --depth 1 "${url}" "${commit}"
git checkout -q --detach FETCH_HEAD
if [ "$(git rev-parse HEAD)" != "${commit}" ]; then
  echo "CHESS_REPO_REF must be a full commit id, got ${commit}" >&2
  exit 1
fi
