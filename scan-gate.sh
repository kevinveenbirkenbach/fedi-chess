#!/bin/sh
set -eu

exec trivy "$1" --scanners vuln --severity CRITICAL --ignore-unfixed --exit-code 1 --no-progress "$2"
