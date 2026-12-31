#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu
cd "$(dirname "$0")"
xcrun --sdk iphoneos clang -arch arm64e -arch arm64 -miphoneos-version-min=15.0 -dynamiclib -fobjc-arc -O2 -Wall -Wextra -Wno-unused-parameter -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore -o Morph.dylib Morph.m
codesign -f -s - Morph.dylib

app=files/Applications/Morph.app
mkdir -p "$app"
xcrun --sdk iphoneos clang -arch arm64 -arch arm64e -miphoneos-version-min=15.0 -fobjc-arc -O2 -Wall -Wextra -Wno-unused-parameter -framework UIKit -framework Foundation -o "$app/MorphSettings" Settings.m
cp Settings-Info.plist "$app/Info.plist"
mkdir -p ../../build
xcrun swiftc -module-cache-path ../../build/swift-module-cache make-icon.swift -o ../../build/morph-icon
../../build/morph-icon "$app"
codesign -f -s - "$app"
