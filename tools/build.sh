#!/bin/sh
# SPDX-License-Identifier: MIT
# Builds everything into build/: each tweak, its package (build/debs), the ports (forks of
# others' tweaks, built with Theos when THEOS is set: tools/build-ports.sh) and the site with
# the package source in it (build/site). The tweaks and packages need Xcode's iOS SDK and
# Python 3; the site needs Node 20 or later as well.
set -e
cd "$(dirname "$0")/.."
PYTHON=${PYTHON:-python3}
"$PYTHON" tools/checkmeta.py
rm -rf build/debs build/site
for tweak in tweaks/*/; do
  "$tweak/build.sh"
  "$PYTHON" tools/mkdeb.py "$tweak" build/debs rootless
  "$PYTHON" tools/mkdeb.py "$tweak" build/debs roothide
done
tools/build-ports.sh
"$PYTHON" tools/mkmeta.py
(cd site && npm ci && npx docusaurus build --out-dir ../build/site)
"$PYTHON" tools/fetch-media.py build/site
"$PYTHON" tools/mkrepo.py build/debs build/site/repo
