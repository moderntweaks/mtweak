#!/bin/sh
# SPDX-License-Identifier: MIT
# Builds Tumble.dylib with the iOS SDK alone (Xcode), for arm64e and arm64, iOS 15 and later.
set -e
cd "$(dirname "$0")"
xcrun --sdk iphoneos clang -arch arm64e -arch arm64 -miphoneos-version-min=15.0 -dynamiclib -fobjc-arc -O2 \
  -framework UIKit -framework Foundation -framework CoreGraphics -framework CoreMotion -framework QuartzCore -o Tumble.dylib Tumble.m
codesign -f -s - Tumble.dylib
echo "Built Tumble.dylib"
