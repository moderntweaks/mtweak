---
title: "A jailbroken device"
description: "What a jailbroken iPhone or iPad needs for tweak work, and how a build gets onto it."
sidebar_position: 4
---

What a jailbroken iPhone or iPad needs for tweak work, and how a build gets onto it.

:::note Not tried by us yet
Everything on this site was built and run in Carryseed. We have not yet run it on a
jailbroken device, so this page is the general shape, not a tested recipe. Corrections are
welcome: [open an issue](https://github.com/moderntweaks/mtweak/issues).
:::

## What the device needs

- **A rootless jailbreak.** Which one depends on the device and its iOS version; the ones in
  use for iOS 15 and later are rootless. This site has no advice on jailbreaking a device and
  no links to tools for it.
- **A package manager**, [Sileo](https://getsileo.app/), Zebra or [Irisin](https://github.com/Lakr233/Irisin). The jailbreak usually installs one.
- **A tweak loader**: ElleKit on most current jailbreaks. Packages ask for it as `mobilesubstrate`.
- **OpenSSH**, from the package manager, if you want to install from your Mac.

## Getting a build onto it

**As a package, from a source.** The way users get it. Add a source in the package manager
and install: for this site's packages that is [`https://mtweak.dev/repo/`](/repo/).

**As a package, by hand.** Copy the `.deb` over and install it with `dpkg`, then restart
SpringBoard:

```sh
scp build/debs/dev.mtweak.tumble_1.0.1_iphoneos-arm64.deb mobile@DEVICE:/tmp/
ssh mobile@DEVICE 'sudo dpkg -i /tmp/dev.mtweak.tumble_1.0.1_iphoneos-arm64.deb && sbreload'
```

**As loose files.** For the fastest loop, copy the library and its filter into the loader's
folder, `/var/jb/Library/MobileSubstrate/DynamicLibraries/`, and restart SpringBoard.
Remember to delete them when you move to a package, or both will load.

## Know your way back

Before the first install, find out how your jailbreak starts **without tweaks** (safe mode,
or a no-tweaks option when it starts). A tweak that hangs SpringBoard at its start leaves no
Home Screen to remove it from; that option, or SSH and `dpkg -r`, is the way back.

It is also why developing in [Carryseed](carryseed.md) first is worth it: there a tweak that
crashes or hangs SpringBoard is taken out again by itself.
