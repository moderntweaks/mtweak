---
title: "A rootless package by hand"
description: "A .deb is an ar archive holding two tarballs. Knowing the layout takes the mystery out of packaging."
sidebar_position: 5
---

A .deb is an ar archive holding two tarballs. Knowing the layout takes the mystery out of packaging.

Rootless systems keep everything a package installs under `/var/jb`. For a tweak that means:

```
/var/jb/Library/MobileSubstrate/DynamicLibraries/Tumble.dylib
/var/jb/Library/MobileSubstrate/DynamicLibraries/Tumble.plist
```

and the package's architecture is `iphoneos-arm64`. (Rootful packages use `iphoneos-arm` and no prefix; roothide uses `iphoneos-arm64e`.)

The `control` file names the package:

```
Package: dev.mtweak.tumble
Name: Tumble
Version: 1.0.0
Architecture: iphoneos-arm64
Section: Tweaks
Depends: mobilesubstrate, firmware (>= 15.0)
Description: The Home Screen's icons follow how the device is held.
```

`mobilesubstrate` is the name every loader provides, so depending on it works with ElleKit and Substitute alike.

![What is in a rootless .deb: an ar archive with three members in order: debian-binary holding 2.0; control.tar.gz holding the control file, architecture iphoneos-arm64; data.tar.gz holding the files under ./var/jb/Library/MobileSubstrate/DynamicLibraries/. RootHide packs the same files as iphoneos-arm64e.](/img/techniques/deb.svg)

The `.deb` itself is an `ar` archive with three members, in this order: `debian-binary` (the text `2.0`), `control.tar.gz` (the control file) and `data.tar.gz` (the files, with paths starting `./` and owned by root). That is little enough to write in fifty lines of any language. This site's packer is [tools/mkdeb.py](https://github.com/moderntweaks/mtweak/blob/main/tools/mkdeb.py), which needs only Python, so packages build on a Mac or in CI without dpkg.

## The same files for RootHide

A RootHide system refuses a rootless package (its architecture is `iphoneos-arm64e`). For a tweak
that names no path under `/var/jb`, `mkdeb.py TWEAK OUT roothide` packs the same files the other
way: [Rootless and RootHide: one tweak, two packages](../background/rootless-roothide.md).

## Dates matter

Package managers, and tools that decide what to restart after an install, tell a changed file by its date and size. Pack every build with the same fixed date and a reinstall can look like no change. Date the files by the build, or in CI by the source's last commit, which also makes the same source give the same package.

## A source is three more files

A package source is a folder with the packages, a `Packages` index (each control file plus `Filename`, `Size` and hashes) and a `Release` file that lists the index's hashes. [tools/mkrepo.py](https://github.com/moderntweaks/mtweak/blob/main/tools/mkrepo.py) writes them.
