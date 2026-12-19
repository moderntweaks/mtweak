---
title: "Rootless and RootHide: one tweak, two packages"
description: "A rootless package does not install on RootHide. The library inside can be the same; what differs is the package, and the paths your code names."
sidebar_position: 4
---

A rootless package does not install on RootHide. The library inside can be the same; what differs is the package, and the paths your code names.

## The two kinds

| | Rootless | RootHide |
| --- | --- | --- |
| Where everything lives | `/var/jb` | A folder with a random name, `/var/containers/Bundle/Application/.jbroot-…` |
| Package architecture | `iphoneos-arm64` | `iphoneos-arm64e` |
| Paths inside the package | Start with `/var/jb/` | Start at the root (`/Library/…`); dpkg there puts them into the folder |
| Scripts start with | `#!/var/jb/bin/sh` | `#!/bin/sh` |
| Tweaks load into | SpringBoard and every app | Only the apps the user picks |

The architecture is what keeps them apart: dpkg on a RootHide system refuses an
`iphoneos-arm64` package outright. We tried it with Tumble's rootless package on a RootHide
iPhone 14 in Carryseed 0.9.3:

```
package architecture (iphoneos-arm64) does not match system (iphoneos-arm64e)
```

So everything built as this site describes elsewhere is **rootless**, and installs only on
rootless systems, until you also make the second package.

## Is my tweak's library the same for both?

It is, if the code never names a path under `/var/jb`. Check:

```sh
grep -n '/var/jb' *.m *.x *.h
strings MyTweak.dylib | grep /var/jb
```

- **Nothing found**: the same `.dylib` goes into both packages. Tumble and this site's two
  examples are like this: they read preferences through `NSUserDefaults`/`CFPreferences`
  and open no file by path.
- **Paths found** (a bundle of images, a settings file opened by path): on RootHide that
  folder has another, random name. Ask for the prefix at run time instead of writing it
  down. Rootless and RootHide each have a small library for this (`libroot`'s
  `JBROOT_PATH`, RootHide's `jbroot()`); a tweak that uses RootHide's is built with
  RootHide's SDK. We have not built one that way.

## One build, two packages

For a tweak with no such paths, the second package is the same files packed differently.
This site's packer does both:

```sh
tweaks/Tumble/build.sh
python3 tools/mkdeb.py tweaks/Tumble build/debs rootless   # …_iphoneos-arm64.deb
python3 tools/mkdeb.py tweaks/Tumble build/debs roothide   # …_iphoneos-arm64e.deb
```

For `roothide` it leaves out the `/var/jb/` prefix, writes `iphoneos-arm64e` into
`control`, and starts the scripts with `#!/bin/sh`
([`tools/mkdeb.py`](https://github.com/moderntweaks/mtweak/blob/main/tools/mkdeb.py)).
`tools/build.sh` makes both for every tweak, and one source can hold both: a package
manager takes the one whose architecture matches the system.

With Theos, the rootless package is `make package THEOS_PACKAGE_SCHEME=rootless`. A RootHide
package needs RootHide's own additions to Theos
([its developer notes](https://github.com/roothide/Developer)); we have not set that up.
For a tweak without paths, repacking as above gives the same result.

## What we have and have not seen

On a RootHide iPhone 14 with iOS 27.2.1 in Carryseed 0.9.3:

- Tumble's **rootless** package: refused by dpkg, as above.
- Tumble's **RootHide** package: installed by dpkg, its files in RootHide's folder. With
  RootHide's ElleKit (1.2-3) installed and the Home Screen picked as an app tweaks go into,
  SpringBoard came up with Tumble loaded, and tilting the device poured the icons as on a
  rootless one.

- **From the source, in Sileo:** RootHide's Sileo added `https://mtweak.dev/repo/`, offered
  Tumble, installed the `iphoneos-arm64e` package (and PreferenceLoader from RootHide's
  repository with it) and offered **Restart SpringBoard**; after it Tumble was loaded. The
  add-source link first answered "Invalid URL" there, then showed Add Source with the address
  filled in.
- **An app, not only SpringBoard:** a test tweak for the Settings app (a pink frame around its
  window) loaded there once Settings was picked, and did not before. The same tweak as a
  rootless package loaded into Settings on a rootless iPhone Duo.

Not tried: a jailbroken device, rootless or RootHide.

## In Carryseed

Carryseed has both kinds, one at a time per device (**Settings > Packages**). For tweak
development the difference is:

| | Rootless device | RootHide device |
| --- | --- | --- |
| `carryseed tweak setup` | Installs ElleKit | Refuses: install ElleKit in Sileo |
| Loose `.dylib` (`tweak install file=X.dylib`) | Yes | No |
| A package (`tweak install file=X.deb`) | Yes | Yes, a RootHide one |
| Tweaks load into | SpringBoard and every app | The apps ticked under **Choose Apps…**; **Home Screen** is SpringBoard |

Develop on a rootless device: the loop is shorter. Use a RootHide device to check the
second package before you publish it.
