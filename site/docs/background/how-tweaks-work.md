---
title: "How a tweak works"
description: "A tweak is a library that a loader puts into a process as it starts. The filter decides which processes, the constructor is where it begins."
sidebar_position: 1
---

A tweak is a library that a loader puts into a process as it starts. The filter decides which processes, the constructor is where it begins.

## The pieces

```
/var/jb/Library/MobileSubstrate/DynamicLibraries/
  Tumble.dylib      the tweak
  Tumble.plist      its filter
```

1. **A process starts.** SpringBoard, an app, a daemon: each begins with dyld loading the
   program and the libraries it names.
2. **The loader gets in first.** A tweak loader (ElleKit, Substitute, Substrate) arranges
   to be loaded into every process, the way the system allows an extra library to be
   inserted at launch.
3. **It reads the filters.** For each tweak in the folder, the loader looks at the `.plist`
   beside it. If the filter names this process, the loader opens the tweak's library.
4. **The tweak's constructor runs.** Opening a library runs its constructors. That function
   is the tweak's first line.

From then on the tweak is ordinary code inside that process, with everything the process
can do: its classes, its views, its files, its entitlements.

## The filter

```
{ Filter = { Bundles = ( "com.apple.springboard" ); }; }
```

`Bundles` lists bundle identifiers: an app's, or a framework's (then the tweak goes into
every process that loads that framework; `com.apple.UIKit` means every app). `Executables`
lists program names instead, for daemons without a bundle. Name as little as you can: every
process a tweak loads into is a process it can break.

## Where the code runs matters

- **SpringBoard** is the Home Screen, Lock Screen, Dock, app switcher and status bar. A tweak
  for any of those goes there, and a crash there takes the whole interface down until it
  restarts.
- **An app** is its own process. A tweak in an app changes only that app, and a crash only
  ends that app.
- **Settings** (`com.apple.Preferences`) is an app like any other; PreferenceLoader is a
  tweak in it that adds other tweaks' pages.

A tweak takes effect when its process next starts. That is why installing one ends with
"Restart SpringBoard", and why an app has to be closed and opened again.

## The constructor

```objc
__attribute__((constructor)) static void start(void) { /* first line of the tweak */ }
```

It runs early: inside dyld, before the process's `main`, before there is an app object or a
window. Set up hooks there, or schedule work for later, and return. Anything that waits
there can hang the process for good: [Do nothing in the constructor](../techniques/constructor.md).

## What a tweak can do once it is in

- **Hook**: replace a method or function with its own ([Hooks](hooks.md)).
- **Reach**: find the process's objects (windows, views, controllers) and change them
  ([Move views, hook nothing](../techniques/no-hooks.md)).
- **Listen**: observe notifications, sensors, preferences.

Most tweaks do all three. The less of the first, the fewer ways a new iOS breaks it.

## Signing and architecture

dyld loads only signed code; an ad hoc signature (`codesign -s -`) is enough on a
jailbroken system and in Carryseed. System processes on current devices are `arm64e`, so
build that slice, and `arm64` beside it for older devices.
