#!/usr/bin/env bash
set -euo pipefail

version=2.105.0
case "$(uname -m)" in
  x86_64)
    gh_arch=amd64
    checksum=79e7ab5db738c48777b696e374f8b428f0647debfb424f44d2f426370407fe2f
    ;;
  aarch64|arm64)
    gh_arch=arm64
    checksum=b1278c75107423d818f1937fd92cafc9e5e9b606631568f68d7fb816f5885a02
    ;;
  *) echo 'Unsupported GitHub CLI architecture' >&2; exit 1 ;;
esac
archive="gh_${version}_linux_${gh_arch}"
temporary="$(mktemp -d)"
trap 'rm -rf "$temporary"' EXIT
curl -fsSL --retry 5 --retry-all-errors "https://github.com/cli/cli/releases/download/v${version}/${archive}.tar.gz" -o "$temporary/gh.tar.gz"
printf '%s  %s\n' "$checksum" "$temporary/gh.tar.gz" | sha256sum --check --status
tar -xzf "$temporary/gh.tar.gz" -C "$temporary" "${archive}/bin/gh"
if [[ -w /usr/local/bin ]]; then
  install -m 0755 "$temporary/${archive}/bin/gh" /usr/local/bin/gh
else
  sudo install -m 0755 "$temporary/${archive}/bin/gh" /usr/local/bin/gh
fi
gh --version
