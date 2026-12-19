#!/bin/sh
# SPDX-License-Identifier: MIT
# Builds MTweakAgent with the mtweak just built and puts it in dist/helper, where the
# command looks for it. Needs Xcode's iOS SDK.
set -e
cd "$(dirname "$0")"
node ../dist/mtweak.js build >/dev/null
mkdir -p ../dist/helper
cp build/MTweakAgent.dylib MTweakAgent.plist ../dist/helper/
echo "  dist/helper/MTweakAgent.dylib"
