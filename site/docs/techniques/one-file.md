---
title: "A tweak is one file"
description: "No project template, no build system: a C or Objective-C file, the iOS SDK's clang, and a filter that says where it loads."
sidebar_position: 1
---

No project template, no build system: a C or Objective-C file, the iOS SDK's clang, and a filter that says where it loads.

A tweak is a dynamic library that a loader (ElleKit, Substitute, Substrate) puts into a process when that process starts. Nothing about that needs a framework. Tumble, the tweak this site ships, is one Objective-C file and builds with one command:

```sh
xcrun --sdk iphoneos clang -arch arm64e -arch arm64 -miphoneos-version-min=15.0 \
  -dynamiclib -fobjc-arc -O2 -framework UIKit -framework CoreMotion \
  -o Tumble.dylib Tumble.m
codesign -f -s - Tumble.dylib
```

Three things make it a tweak:

- **A constructor.** A function marked `__attribute__((constructor))` runs when the library is loaded. That is the tweak's entry point.
- **A filter.** `Tumble.plist` beside the library names the processes it goes into: `{ Filter = { Bundles = ( "com.apple.springboard" ); }; }`.
- **A signature.** dyld refuses unsigned code. An ad hoc signature (`codesign -s -`) is enough on a jailbroken or emulated system.

![A tweak is one file: Tumble.m built by clang into Tumble.dylib, then three things that make it a tweak: a constructor, a filter naming SpringBoard, a signature. The loader, ElleKit, reads the filter and puts the library into SpringBoard as it starts.](/img/techniques/one-file.svg)

Build both `arm64e` and `arm64`: system processes on current hardware are arm64e, older devices and some loaders want arm64.

## When a framework earns its place

Theos and Logos earn their place when a tweak hooks many methods: `%hook` is far shorter than the runtime calls it stands for. For a tweak that hooks little or nothing, they add a toolchain to install and a layer between you and the error message. Start with one file; move when the file asks for it.
