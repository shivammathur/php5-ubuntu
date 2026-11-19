#!/usr/bin/env bash
# Fetch and verify build tools with the host TLS stack before entering Trusty.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=scripts/backports/common.sh
. "$here/common.sh"
destination=$1
mkdir -p "$destination"
while IFS= read -r item; do
  name=$(jq -r .name <<< "$item")
  expected=$(jq -r .sha256 <<< "$item")
  if [[ ! -f "$destination/$name" ]] || [[ "$(sha256 "$destination/$name")" != "$expected" ]]; then
    download "$(jq -r .origin <<< "$item")" "$destination/$name" "$expected"
  fi
  verify_sha256 "$destination/$name" "$expected"
done < <(jq -c '.[]' "$here/downloads.json")
