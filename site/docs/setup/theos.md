---
title: "Set up Theos"
description: "The build system most tweaks use: install it, write a hook in Logos, build a rootless package, and install it."
sidebar_position: 2
---

The build system most tweaks use: install it, write a hook in Logos, build a rootless package, and install it.

[Theos](https://theos.dev/) gives you three things the bare compiler does not: **Logos**, a
small language in which a hook is three lines; **makefiles** that know how to build for iOS;
and **`make package`**, which produces the `.deb`. If your tweak hooks methods, or you work
on someone else's tweak, this is the toolchain to use. (Our own Tumble hooks nothing, which
is why it gets by with [one file and clang](toolchain.md). Both ways end in the same kind of
library and package.)

This page was run as written on a Mac with Xcode, building with Theos from its repository
in December 2026 and installing into an iPhone Duo with iOS 27.2.1 in Carryseed 0.9.3.

## Install

You need Xcode (for the iOS SDK and clang) and `ldid`, which Theos signs with:

```sh
brew install ldid
```

Then Theos itself. Its [installation guide](https://theos.dev/docs/installation-macos) has
an installer script; by hand it is a clone and one variable:

```sh
git clone --recursive https://github.com/theos/theos.git ~/theos
echo 'export THEOS=~/theos' >> ~/.zshrc
export THEOS=~/theos
```

On a Mac, Theos builds with Xcode's own toolchain and SDK, so there is nothing else to
download. (It prints a notice that macOS's `make` is old and builds on one core; that is
harmless. `brew install make` and using `gmake` removes it.)

## A project

A Theos tweak is a folder with four files. This one is
[`examples/HelloIcons`](https://github.com/moderntweaks/mtweak/tree/main/examples/HelloIcons)
in our repository; `$THEOS/bin/nic.pl` makes the same skeleton by asking you a few questions.

**`Makefile`**: what to build.

```makefile
TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HelloIcons
HelloIcons_FILES = Tweak.x
HelloIcons_CFLAGS = -fobjc-arc
HelloIcons_FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
```

`TARGET` says: iOS, clang, the newest SDK installed, running on iOS 15.0 and later. Build
both architectures; system processes are `arm64e`.

**`Tweak.x`**: the code, in Logos.

```logos
#import <UIKit/UIKit.h>

%hook SBIconView
- (void)layoutSubviews {
  %orig;
  static BOOL said;
  if (!said) {
    said = YES;
    NSLog(@"HelloIcons: an icon laid out, %@", NSStringFromCGRect(((UIView *)self).frame));
  }
  ((UIView *)self).alpha = 0.5;
}
%end

%ctor {
  NSLog(@"HelloIcons: loaded into %@", NSBundle.mainBundle.bundleIdentifier);
}
```

`%hook Class … %end` replaces the methods written inside it, `%orig` calls the original,
and `%ctor` is the constructor. `SBIconView` is a private class of SpringBoard: there is no
header for it, so the hook treats `self` as the `UIView` it is.

**`HelloIcons.plist`**: where it loads.

```
{ Filter = { Bundles = ( "com.apple.springboard" ); }; }
```

**`control`**: the package.

```
Package: dev.mtweak.helloicons
Name: HelloIcons
Version: 0.0.1
Architecture: iphoneos-arm
Description: The Home Screen's icons, half see-through. An example for the Theos guide.
Maintainer: Modern Tweaks
Author: Modern Tweaks
Section: Tweaks
Depends: mobilesubstrate (>= 0.9.5000)
```

Leave `Architecture` as `iphoneos-arm`: building for rootless rewrites it to `iphoneos-arm64`.

## Build

```sh
make package THEOS_PACKAGE_SCHEME=rootless FINALPACKAGE=1
```

```
==> Preprocessing Tweak.x…
==> Compiling Tweak.x (arm64e)…
==> Linking tweak HelloIcons (arm64e)…
==> Signing HelloIcons…
dm.pl: building package `dev.mtweak.helloicons:iphoneos-arm64' in `./packages/dev.mtweak.helloicons_0.0.1_iphoneos-arm64.deb'
```

`THEOS_PACKAGE_SCHEME=rootless` puts the files under `/var/jb` and sets the architecture
(a RootHide system needs [a second package](../background/rootless-roothide.md));
without it you get a package for old, rootful jailbreaks. `FINALPACKAGE=1` builds optimized
and leaves the build number out of the version.

## Install and look

In Carryseed ([set up](carryseed.md) first):

```sh
carryseed tweak install file=packages/dev.mtweak.helloicons_0.0.1_iphoneos-arm64.deb
carryseed log match=HelloIcons
```

```
"springboard" : "loaded"

HelloIcons: loaded into com.apple.springboard
HelloIcons: an icon laid out, {{-69, 54}, {334, 172}}
```

and the Home Screen's icons are half see-through. Take it out again with
`carryseed tweak remove name=HelloIcons`.

On a jailbroken device, Theos installs over SSH itself: set `THEOS_DEVICE_IP` and run
`make package install` with the same options ([A jailbroken device](device.md); we have not
run that step).

## The loop

Edit `Tweak.x`, then:

```sh
make package THEOS_PACKAGE_SCHEME=rootless FINALPACKAGE=1 && \
  carryseed tweak install file="$(ls -t packages/*.deb | head -1)"
```

Each round answers with `loaded`, `not loaded`, `crashed` or `hung`, and for the last two
the tweak is already out again.

## Logos in one table

| You write | It means |
| --- | --- |
| `%hook Class` … `%end` | Replace the methods inside, in that class. |
| `%orig` | Call the original, with the same arguments (`%orig(a, b)` with others). |
| `%new` | The method that follows is added to the class, not replaced. |
| `%ctor { … }` | The constructor: runs when the tweak is loaded. |
| `%group Name` … `%end`, `%init(Name)` | Hooks that are only put in when you say so, for example per iOS version. |
| `%c(Class)` | The class looked up by name at run time, for classes without a header. |
| `%hookf(type, name, args…)` | Hook a C function. |

What these expand to, and what each kind of hook costs, is in [Hooks](../background/hooks.md).

## When something goes wrong

- **`not loaded`**: the filter names the wrong bundle, or the library lacks an `arm64e` slice (check `ARCHS`).
- **The hook never runs**: the class or method is not what this iOS uses. Log from `%ctor` first to see that the tweak is in; then log `NSClassFromString(@"…")`. (Our first try at this example hooked `SBDockView`, which never laid out on an iPhone Duo.)
- **`crashed`**: read `carryseed log previous=true`; the exception is in the last lines.
- **A link error about a symbol**: add the framework to `HelloIcons_FRAMEWORKS`.
