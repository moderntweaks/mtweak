---
title: "The course: from nothing to a tweak others install"
sidebar_label: "The course"
description: "Seven lessons in order, from setting up to shipping a package and handing rounds to a coding agent. Each says what you do, what you end with, and which pages to read."
sidebar_position: 1
---

Seven lessons, in order. Each one says what you will do and what you will have at the end, and
points at the pages that teach it. Every page was run as written, and says on which version.
The finished code of every lesson is on the [Examples](/examples/) page.

You need an Apple Silicon Mac with Xcode. Objective-C helps from lesson 2 on; for lesson 7 you
need none.

## 1. Get ready

**You do:** check that Xcode builds for iOS, install Carryseed, make an iPhone in it with
rootless packages and tweaks turned on, and install the loader.

**You end with:** a device on your Mac that takes tweaks, and a `carryseed` command that says
whether a tweak loaded.

**Read:** [Set up the tools](setup/toolchain.md), then
[Set up Carryseed for tweaks](setup/carryseed.md). Working on a jailbroken iPhone instead?
[A jailbroken device](setup/device.md) replaces the second.

## 2. A first tweak, with no hooks

**You do:** list what SpringBoard has on screen, then lean every Home Screen icon a little, by
changing views that are already there. One `.m` file, built with Xcode's compiler alone.

**You end with:** [SpringPlay](/examples/#springplay), installed and visibly working.

**Read:** [Getting started](getting-started.md), steps 1 and 2. Then
[the loop](techniques/loop.md): build, install, look, the three commands you will use from now
on.

## 3. A first hook, with Theos

**You do:** install Theos, write a hook in Logos that fades every icon, and build it as a
package.

**You end with:** [HelloIcons](/examples/#helloicons), and a rule of thumb for when a tweak
needs hooks and Theos, and when it does not.

**Read:** [Getting started](getting-started.md), step 3, and
[Set up Theos](setup/theos.md).

## 4. Know what you built

**You do:** read how a loader puts a tweak into a process, what a hook really replaces, and the
two habits that keep a tweak from breaking what it goes into.

**You end with:** the words and the picture you need to read other people's tweaks.

**Read:** [How a tweak works](background/how-tweaks-work.md), [Hooks](background/hooks.md),
[A tweak is one file](techniques/one-file.md),
[Do nothing in the constructor](techniques/constructor.md). Keep [the words](background/words.md)
open beside them.

## 5. A tweak for an app, and finding out why it broke

**You do:** start a tweak for Notes with `mtweak new`, hook `UILabel` without Theos, send it to
the device over SSH as you would to a phone, then look at it with the tools on the device:
where its files went, whether it loaded, and, after you break it on purpose, why it crashed.

**You end with:** [LoudNotes](/examples/#loudnotes), and the habit of looking before you hook.

**Read:** [Tutorial: a tweak with the tools on the device](tools-tutorial.md), with
[Tools on the device](setup/tools.md) for what each tool is.

## 6. Settings and a package

**You do:** give a tweak settings of its own, then pack it for rootless and RootHide, by hand
and with `mtweak package`, and see what a package source is made of.

**You end with:** two `.deb` files that install on jailbroken iPhones and iPads, and the know-how
to put them in a source.

**Read:** [Settings that need no one else](techniques/settings.md),
[A rootless package by hand](techniques/rootless-deb.md),
[Rootless, packages and sources](background/packages.md),
[Rootless and RootHide](background/rootless-roothide.md), and
[the mtweak command](cli.md).

## 7. Let an agent do the rounds

**You do:** install the `mtweak` skill in your coding agent, open a page in Carryseed, and say
what should be different. The agent looks into the app, writes the tweak, installs it and
checks the screen, round after round.

**You end with:** a tweak you described rather than wrote, and a feel for what an agent manages
and where it stops.

**Read:** [Tweaks with a coding agent](agent.md).

## After the course

- [Move views, leave the layout alone](techniques/no-hooks.md) and
  [Reading the hinge](techniques/hinge.md): techniques from a larger tweak.
- [Tumble](/tweaks/tumble/): the whole of a real tweak, with settings, motion and the hinge,
  [in one file](https://github.com/moderntweaks/mtweak/blob/main/tweaks/Tumble/Tumble.m).
- Ask on [Telegram](https://t.me/moderntweaks) or [Discord](https://discord.gg/wBMKzuYubX), and
  show what you made.
