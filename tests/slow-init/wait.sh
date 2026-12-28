#!/usr/bin/env bash
set -euo pipefail

touch /tmp/init-runs
until [[ -e /tmp/init-may-end ]]; do
  sleep 0.2
done
