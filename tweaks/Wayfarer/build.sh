#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu
cd "$(dirname "$0")"
xcrun --sdk iphoneos clang -arch arm64e -arch arm64 -miphoneos-version-min=15.0 -dynamiclib -fobjc-arc -O2 -Wall -framework UIKit -framework Foundation -framework QuartzCore -framework CoreGraphics -o Wayfarer.dylib Wayfarer.m
codesign -f -s - Wayfarer.dylib
