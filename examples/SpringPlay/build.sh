#!/bin/sh
# SPDX-License-Identifier: MIT
# Builds SpringPlay.dylib with the iOS SDK alone (Xcode), for arm64e and arm64, iOS 15 and later.
set -e
cd "$(dirname "$0")"
xcrun --sdk iphoneos clang -arch arm64e -arch arm64 -miphoneos-version-min=15.0 -dynamiclib -fobjc-arc -O2 \
  -framework UIKit -framework Foundation -framework CoreGraphics -o SpringPlay.dylib SpringPlay.m
codesign -f -s - SpringPlay.dylib
echo "Built SpringPlay.dylib"
