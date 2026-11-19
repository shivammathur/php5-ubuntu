#!/usr/bin/env bash
# Use the distribution's default Ubuntu mirrors, never a provider's regional mirror.
set -euo pipefail
root=${APT_ROOT:-}
release_file="$root/etc/os-release"
[[ -f "$release_file" ]] || exit 0
# shellcheck source=/dev/null
. "$release_file"
[[ ${ID:-} = ubuntu ]] || exit 0
architecture=${APT_ARCH:-$(dpkg --print-architecture)}
archive=http://archive.ubuntu.com/ubuntu
security=http://security.ubuntu.com/ubuntu
case "$architecture" in
  amd64|i386) ;;
  arm64)
    # ARM64 moved to the main archive in Ubuntu 25.10.
    if [[ ${VERSION_ID%%.*} -lt 25 || ( ${VERSION_ID%%.*} -eq 25 && ${VERSION_ID#*.} -lt 10 ) ]]; then
      archive=http://ports.ubuntu.com/ubuntu-ports
      security=$archive
    fi ;;
  *) archive=http://ports.ubuntu.com/ubuntu-ports; security=$archive ;;
esac
privilege=()
[[ -n "$root" || $EUID = 0 ]] || privilege=(sudo)
temporary=$(mktemp)
trap 'rm -f "$temporary"' EXIT
while IFS= read -r -d '' file; do
  # Match official regional/EC2/Azure mirrors only. Leave PPAs and other vendors alone.
  sed -E \
    -e "s#https?://security\.ubuntu\.com/ubuntu/?#$security#g" \
    -e "s#https?://([[:alnum:].-]+\.)?archive\.ubuntu\.com/ubuntu/?#$archive#g" \
    -e "s#https?://ports\.ubuntu\.com/ubuntu-ports/?#$archive#g" \
    -e "s#mirror://mirrors\.ubuntu\.com/mirrors\.txt#$archive#g" "$file" > "$temporary"
  if ! cmp -s "$temporary" "$file"; then
    "${privilege[@]}" tee "$file" < "$temporary" > /dev/null
    echo "Restored default Ubuntu mirrors in ${file#"$root"}"
  fi
done < <(find "$root/etc/apt" -maxdepth 2 -type f \( -name '*.list' -o -name '*.sources' \) -print0)
echo "Ubuntu $VERSION_ID $architecture: default archive $archive; security $security"
