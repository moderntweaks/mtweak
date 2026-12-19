---
title: "The words"
description: "A glossary: the names you meet in tweak development, each in a sentence or two."
sidebar_position: 5
---

A glossary: the names you meet in tweak development, each in a sentence or two.

- **SpringBoard**: The process that draws the Home Screen, Lock Screen, Dock and status bar (`com.apple.springboard`). Most interface tweaks load here.
- **dyld**: The system's loader: it starts every process by loading the program and its libraries. Constructors run inside it.
- **Shared cache**: One large file holding nearly all of the system's frameworks, already linked together. It is why system frameworks are not separate files on the device.
- **Tweak**: A dynamic library plus a filter, loaded into existing processes to change them.
- **Filter**: The `.plist` beside a tweak naming the bundles or executables it loads into.
- **Constructor**: A function marked `__attribute__((constructor))`, run when its library is loaded: a tweak's entry point.
- **Hook**: Replacing a method or function with yours while keeping the original callable.
- **ElleKit, Substitute, Substrate**: Tweak loaders and hooking libraries. Substrate (Cydia Substrate) is the original; ElleKit is the one current jailbreaks ship. Packages name any of them as `mobilesubstrate`.
- **Theos**: The common build system for tweaks: makefiles, templates, packaging.
- **Logos**: Theos's small language (`%hook`, `%orig`, `%ctor`) that expands to Objective-C runtime calls.
- **arm64e**: The architecture of current Apple devices' system code, with pointer authentication. A tweak for system processes needs this slice.
- **Pointer authentication (PAC)**: Signatures kept in a pointer's unused bits and checked before use. It is why hooking C functions on arm64e is delicate.
- **Ad hoc signature**: A code signature with no identity (`codesign -s -`). Enough for dyld on a jailbroken system or in Carryseed.
- **Entitlements**: Permissions built into a program's signature. A tweak has those of the process it is in.
- **Rootless**: The layout of current jailbreaks: everything added lives under `/var/jb`, the system volume stays untouched.
- **RootHide**: A layout that keeps the added tree in a folder with a random name and loads tweaks only into the apps the user picks. Its packages are `iphoneos-arm64e`; rootless ones do not install there.
- **Procursus**: The collection of Unix packages (apt, dpkg, a shell, tools) that rootless systems are bootstrapped from.
- **dpkg, apt**: Debian's package tools, as used on jailbroken iOS: `dpkg` installs a `.deb`, `apt` fetches from sources and resolves dependencies.
- **Irisin, Sileo, Zebra**: Package managers with an interface, on top of apt sources.
- **Source (repo)**: A web folder with a `Packages` index and `.deb` files that a package manager reads.
- **Depiction**: The page a package manager shows for a package.
- **PreferenceLoader**: A tweak in the Settings app that adds other tweaks' settings pages from plists.
- **Safe mode**: Starting SpringBoard without tweaks after one crashed it, so that the tweak can be removed.
- **Respring**: Restarting SpringBoard, which is when tweaks in it are loaded anew.
- **Carryseed**: iOS's user space on an Apple Silicon Mac, with packages and tweaks as settings: where this site's tweaks are developed.
- **iDroid**: The project Carryseed comes from: the same iOS user space on Android phones.
