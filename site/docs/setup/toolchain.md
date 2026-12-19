---
title: "Set up the tools"
description: "Xcode's iOS SDK is enough to build a tweak that hooks little. For hooks, add Theos."
sidebar_position: 1
---

Xcode's iOS SDK is enough to build a tweak that hooks little. For hooks, add [Theos](theos.md).

## What you need

- **A Mac with Xcode.** The iOS SDK and its `clang` come with it. Check:

  ```sh
  xcrun --sdk iphoneos --show-sdk-path
  ```

  If that prints a path, you can build tweaks. If it complains, open Xcode once, let it
  install its components, and choose it with `sudo xcode-select -s /Applications/Xcode.app`.
- **Python 3**, only if you pack packages with this site's scripts. macOS's own
  `python3` (from the command line tools) is enough.

That is the whole list for Tumble and the technique notes. No `dpkg` on the Mac, no `ldid`:
`codesign`, which macOS has, signs the library.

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

## Or with Theos

Most tweaks are built with [Theos](https://theos.dev/): its Logos language makes a hook
three lines, and `make package` makes the `.deb`. If your tweak hooks methods, start there:
[Set up Theos](theos.md), with an example built and installed step by step.

## Next

A place to run what you built: [Carryseed](carryseed.md) on your Mac, or [a jailbroken device](device.md).
