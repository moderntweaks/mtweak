---
title: "Rootless, packages and sources"
description: "Where a tweak's files live, what a .deb is, and how a source gets it to a package manager."
sidebar_position: 3
---

Where a tweak's files live, what a .deb is, and how a source gets it to a package manager.

## Rootless

On current iOS the system volume is sealed and read-only. Jailbreaks for iOS 15 and later
therefore put everything they add under one writable folder, reached as **`/var/jb`**: a
small Unix tree with its own `bin`, `usr`, `etc` and `Library`. That layout is called
rootless. Older jailbreaks wrote into `/` itself ("rootful").

For a tweak it changes two things:

| | Rootful (old) | Rootless |
| --- | --- | --- |
| Tweaks folder | `/Library/MobileSubstrate/DynamicLibraries/` | `/var/jb/Library/MobileSubstrate/DynamicLibraries/` |
| Package architecture | `iphoneos-arm` | `iphoneos-arm64` |

A path your code opens by hand needs the prefix too. Paths the system gives you (a bundle's
path, the preferences of the current user) need nothing.

RootHide is a third layout: the tree sits in a folder with a random name, and tweaks go only
into the apps the user picks. Its packages are a different architecture (`iphoneos-arm64e`),
so a rootless package does not install there:
[Rootless and RootHide: one tweak, two packages](rootless-roothide.md).

## A package

A `.deb` is an `ar` archive with three members:

```
debian-binary     the text "2.0"
control.tar.gz    control (the description), and scripts such as postinst
data.tar.gz       the files, with their full paths
```

`control` is a few lines:

```
Package: dev.mtweak.tumble
Name: Tumble
Version: 1.0.1
Architecture: iphoneos-arm64
Depends: mobilesubstrate, firmware (>= 15.0)
Description: The Home Screen's icons follow how the device is held.
```

`Package` is the identifier `dpkg` knows it by; `Depends` is what must be installed first
(`mobilesubstrate` is the name every tweak loader answers to). The scripts run on install
and removal; a tweak's `postinst` usually only asks the package manager to offer a
SpringBoard restart. The details, with a packer you can read:
[A rootless package without dpkg](../techniques/rootless-deb.md).

## A source

A source (a "repo") is a folder on a web server:

```
Packages        every package's control fields, plus the file's name, size and hashes
Packages.gz     the same, compressed (also .bz2, .xz)
Release         the source's name and description, and the hashes of the Packages files
debs/           the .deb files
CydiaIcon.png   its icon
```

A package manager fetches `Release` and `Packages`, shows what is there, and downloads a
`.deb` when you ask, checking it against the hash in the index. Updating a package means
publishing a higher `Version`.

Ours is built by one script ([`tools/mkrepo.py`](https://github.com/moderntweaks/mtweak/blob/main/tools/mkrepo.py))
in CI and published with this site: [the package source](/repo/). A `Release` can be signed
with GPG so that the index itself is verified; ours is not yet, and relies on HTTPS.

## Depictions

The page a package manager shows for a package comes from the package's own fields:
`Depiction` is a web page, `SileoDepiction` a JSON description that Sileo draws natively,
`Icon` a picture. They are links, so they can change without a new version.
