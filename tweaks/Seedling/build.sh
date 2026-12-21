#!/bin/sh
# SPDX-License-Identifier: MIT
# Draws Seedling's icons into files/Library/Themes/Seedling.theme (macOS, Swift).
set -e
cd "$(dirname "$0")"
theme=files/Library/Themes/Seedling.theme
rm -rf files
mkdir -p "$theme/IconBundles"
cp Info.plist "$theme/Info.plist"
swift mkicons.swift "$theme/IconBundles"
echo "Built $theme"
