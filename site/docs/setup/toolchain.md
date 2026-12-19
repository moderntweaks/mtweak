---
title: "Set up the tools"
description: "Xcode's iOS SDK is enough to build a tweak. Theos is optional, for when a tweak hooks a lot."
sidebar_position: 1
---

Xcode's iOS SDK is enough to build a tweak. Theos is optional, for when a tweak hooks a lot.

## What you need

- **A Mac with Xcode.** The iOS SDK and its `clang` come with it. Check:

  ```sh
  xcrun --sdk iphoneos --show-sdk-path
  ```

  If that prints a path, you can build tweaks. If it complains, open Xcode once, let it
  install its components, and choose it with `sudo xcode-select -s /Applications/Xcode.app`.
- **Python 3**, only if you pack packages with this site's scripts. macOS's own
  `python3` (from the command line tools) is enough.

That is the whole list for everything on this site. No Theos, no `dpkg` on the Mac, no
`ldid`: `codesign`, which macOS has, signs the library.

## Check it with a real build

```sh
git clone https://github.com/moderntweaks/mtweak
cd mtweak
tweaks/Tumble/build.sh        # Tumble.dylib, arm64e and arm64
tools/build.sh                # every tweak, its .deb, and this site's package source in build/
```

`tweaks/Tumble/build.sh` is seven lines: one `clang` call and one `codesign`. Read it; it is the
template for your own tweak ([A tweak is one file](../techniques/one-file.md)).

## A tweak of your own

A tweak is a folder with three files:

```
MyTweak/
  MyTweak.m        the code, with a constructor
  MyTweak.plist    the filter: which processes it loads into
  build.sh         the clang call
```

```objc
// MyTweak.m
#import <Foundation/Foundation.h>

__attribute__((constructor)) static void start(void) {
  NSLog(@"MyTweak: loaded into %@", NSBundle.mainBundle.bundleIdentifier);
}
```

```
{ Filter = { Bundles = ( "com.apple.springboard" ); }; }
```

```sh
xcrun --sdk iphoneos clang -arch arm64e -arch arm64 -miphoneos-version-min=15.0 \
  -dynamiclib -fobjc-arc -O2 -framework Foundation -o MyTweak.dylib MyTweak.m
codesign -f -s - MyTweak.dylib
```

Keep the constructor that small: log, then return. What goes wrong when it does more is in
[Do nothing in the constructor](../techniques/constructor.md).

## Theos, when you want it

[Theos](https://theos.dev/) is the build system most tweaks use. Its Logos language turns

```logos
%hook SBIconView
- (void)layoutSubviews { %orig; /* yours */ }
%end
```

into the Objective-C runtime calls it stands for, and `make package` produces the `.deb`. It
is worth installing when a tweak hooks many methods or when you work on an existing Theos
project. Install it as [its own guide](https://theos.dev/docs/installation-macos) says, and
build for rootless:

```sh
make package THEOS_PACKAGE_SCHEME=rootless FINALPACKAGE=1
```

The package it makes installs the same way as ours, on Carryseed or a device. We have not
built this site's tweaks with Theos; Carryseed's own guide covers installing a Theos package
([Developing tweaks](https://carryseed.com/docs/tweak-development/)).

## Next

A place to run what you built: [Carryseed](carryseed.md) on your Mac, or [a jailbroken device](device.md).
