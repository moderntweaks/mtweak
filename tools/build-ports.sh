#!/bin/sh
# SPDX-License-Identifier: MIT
# Builds the ports (ports/ports.json): each fork at its pinned commit, with Theos ($THEOS) for
# rootless and RootHide's Theos ($THEOS_ROOTHIDE) for RootHide, into build/debs, and copies each
# one's icon to site/static/tweaks/SLUG/icon.png. Without THEOS it says so and builds nothing;
# without THEOS_ROOTHIDE, only the rootless packages.
set -e
cd "$(dirname "$0")/.."
PYTHON=${PYTHON:-python3}
if [ -z "$THEOS" ] || [ ! -d "$THEOS/makefiles" ]; then
  echo "build-ports: THEOS is not set to a Theos checkout; the ports are left out"
  exit 0
fi
mkdir -p build/debs build/ports
"$PYTHON" - <<'PY' > build/ports/list
import json
for p in json.load(open("ports/ports.json")):
    print(p["slug"], p["fork"], p["commit"], p["package"], p["version"], p["icon"])
PY
while read -r slug fork commit package version icon; do
  dir="build/ports/$slug"
  rm -rf "$dir"
  git init -q "$dir"
  git -C "$dir" fetch -q --depth 1 "https://github.com/$fork.git" "$commit"
  git -C "$dir" checkout -q FETCH_HEAD
  git -C "$dir" submodule -q update --init --depth 1
  (cd "$dir" && make -s package THEOS_PACKAGE_SCHEME=rootless FINALPACKAGE=1 >/dev/null)
  deb="$dir/packages/${package}_${version}_iphoneos-arm64.deb"
  [ -f "$deb" ] || { echo "build-ports: $slug did not make $deb" >&2; ls "$dir/packages" >&2; exit 1; }
  cp "$deb" build/debs/
  echo "Built $deb"
  if [ -n "$THEOS_ROOTHIDE" ]; then
    find "$dir" -name .theos -type d -prune -exec rm -rf {} +
    (cd "$dir" && THEOS="$THEOS_ROOTHIDE" make -s package THEOS_PACKAGE_SCHEME=roothide FINALPACKAGE=1 >/dev/null)
    deb="$dir/packages/${package}_${version}_iphoneos-arm64e.deb"
    [ -f "$deb" ] || { echo "build-ports: $slug did not make $deb" >&2; ls "$dir/packages" >&2; exit 1; }
    cp "$deb" build/debs/
    echo "Built $deb"
  fi
  mkdir -p "site/static/tweaks/$slug"
  cp "$dir/$icon" "site/static/tweaks/$slug/icon.png"
done < build/ports/list
