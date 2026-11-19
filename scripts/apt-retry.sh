#!/usr/bin/env bash
# Retry transient APT failures without errexit escaping the recovery path.
set -euo pipefail
for attempt in 1 2 3 4 5; do
  if apt-get -o Acquire::Retries=3 -o Acquire::http::Timeout=30 -o Acquire::https::Timeout=30 "$@"; then
    exit 0
  fi
  [[ $attempt -lt 5 ]] || exit 1
  if [[ ${1:-} != update ]]; then
    apt-get clean || true
    apt-get -o Acquire::Retries=3 -o Acquire::http::Timeout=30 -o Acquire::https::Timeout=30 update || true
  fi
  sleep "$((attempt * 5 + RANDOM % 5))"
done
