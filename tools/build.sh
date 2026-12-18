#!/bin/sh
# SPDX-License-Identifier: MIT
# Builds everything into build/: each tweak, its package (build/debs) and the site with the
# package source in it (build/site). Needs Xcode's iOS SDK and Python 3; nothing else.
set -e
cd "$(dirname "$0")/.."
PYTHON=${PYTHON:-python3}
rm -rf build/debs build/site
for tweak in tweaks/*/; do
  "$tweak/build.sh"
  "$PYTHON" tools/mkdeb.py "$tweak" build/debs
done
"$PYTHON" tools/mksite.py build/site build/debs
