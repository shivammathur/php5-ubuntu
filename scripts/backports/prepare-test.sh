#!/usr/bin/env bash
# Install current distribution prerequisites before the bundled legacy libraries.
set -euo pipefail
package=$1
. /etc/os-release
architecture=$(dpkg --print-architecture)
mapfile -t dependencies < <(python3 - "$package/deps" "$VERSION_ID" "$architecture" <<'PYTHON'
import pathlib
import re
import subprocess
import sys

root, version, arch = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3]
assert version in {"22.04", "24.04", "26.04"}
records = []
for directory in (root / version, root / "all"):
    for path in directory.iterdir():
        if path.name.endswith(("_" + arch + ".deb", "_" + arch)):
            text = subprocess.check_output(["dpkg-deb", "-f", str(path)], text=True)
            records.append(dict(re.findall(r"^([A-Za-z-]+): (.*)$", text, re.M)))
provided = {record["Package"] for record in records}
aliases = {"libgcc1": "libgcc-s1", "libc-dev": "libc6-dev"}
if version != "22.04":
    aliases.update({"libglib2.0-0": "libglib2.0-0t64", "libgnutls30": "libgnutls30t64"})
required = {"apache2", "nginx", "curl", "jq", "zstd"}
for record in records:
    for dependency in (record.get("Depends", "") + "," + record.get("Pre-Depends", "")).split(","):
        alternatives = [part.strip().split(" ")[0].split(":")[0] for part in dependency.split("|") if part.strip()]
        if alternatives and not provided.intersection(alternatives):
            required.add(aliases.get(alternatives[0], alternatives[0]))
print("\n".join(sorted(required)))
PYTHON
)
[[ ${#dependencies[@]} -gt 0 ]]
sudo bash "$(dirname "$0")/../apt-retry.sh" update -qq
sudo env DEBIAN_FRONTEND=noninteractive bash "$(dirname "$0")/../apt-retry.sh" install -y "${dependencies[@]}"
