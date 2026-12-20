---
title: "Set up Carryseed for tweaks"
description: "A device on your Mac to install tweaks into: the newest iOS, no jailbreak, and a command that tells you whether the tweak loaded."
sidebar_position: 3
---

A device on your Mac to install tweaks into: the newest iOS, no jailbreak, and a command that tells you whether the tweak loaded.

[Carryseed](https://carryseed.com/) runs the user space of an unmodified iOS on an Apple
Silicon Mac. Its kernel is its own, so there is nothing to jailbreak: packages, a tweak
loader and a root shell are settings. This page is the short version for tweak work, tried
with Carryseed 0.9.3 and 0.10; Carryseed's guides have the rest.

## What you need

- An Apple silicon Mac with macOS 27 or newer, and about 40 GB of free disk space.
- The iPhone 14, iPad mini and iPad Air run on any Apple silicon Mac. The iPhone Duo and
  iPhone 18 Pro need an M5 or later. The iPhone 18 Pro does not take packages.
- Carryseed **0.9.0 or later** for the tweak commands, **0.9.3** for packages on an iPad.

## 1. Install Carryseed and make a device

```sh
brew install --cask everettjf/tap/carryseed
```

or download it from [the releases page](https://github.com/everettjf/carryseed/releases/latest).
Open it, choose a model, **Create**, then **Start**. The first start downloads about 11 GB of
firmware from Apple and prepares it; the first boot takes several minutes. Make a device you
keep for development: what follows opens its iOS to whoever runs the command.

## 2. Turn on three things

In Carryseed's **Settings** (Command-comma):

| Where | What | Why |
| --- | --- | --- |
| **General** | **Develop on this device** | Lets the `carryseed` command put files into this device's iOS, run programs in it, install tweaks and read logs. |
| **Packages** | **Rootless**, with **Tweaks** on | Installs the Irisin package manager (Sileo before Carryseed 0.10) and the Procursus packages under `/var/jb`, and lets a loader put tweaks into SpringBoard and apps. |
| **Agents** | **Let agents see devices' screens** and **Let agents control devices** | The `carryseed` command works through this service, whether you type it or a coding agent does. |

Restart the device (the Packages tab offers **Restart iOS**).

Choose **Rootless**, not RootHide, for the device you develop on: `tweak setup` and loose tweaks
work only there ([the difference](../background/rootless-roothide.md)).

## 3. The command, and the loader

Installed with Homebrew, `carryseed` is on your path. Otherwise it is at
`/Applications/Carryseed.app/Contents/MacOS/carryseed`. Then, once per device:

```sh
carryseed tweak setup
```

This installs [ElleKit](https://ellekit.space/), which loads tweaks, from its own package source.
Carryseed 0.9.11 to 0.10.16 stop here with "Unmet dependencies" on a device with Irisin: update
to 0.10.17 or later, or add `https://ellekit.space/` in Irisin and install ElleKit there.

## 4. The first install

```sh
cd mtweak/tweaks/Tumble
./build.sh
carryseed tweak install file=Tumble.dylib
```

```json
{
  "installed" : "Tumble",
  "reloaded" : { "com.apple.springboard" : "restarted" },
  "springboard" : "loaded"
}
```

`loaded` means SpringBoard came up with the tweak in it. `not loaded` means it came up
without it (check the filter, and that the library has an `arm64e` slice). `crashed` and
`hung` mean Carryseed already took the tweak out again and the Home Screen is back.

Now move the device and look:

```sh
carryseed tilt roll=30
carryseed screen out=now.png
carryseed log match=Tumble
```

A package installs the same way (`carryseed tweak install file=Some.deb`), and so does
anything from a source: open Irisin (or Sileo) on the device and add
[`https://mtweak.dev/repo/`](/repo/).

## Let an agent do it

`carryseed mcp` is an MCP server with the same commands, and `carryseed skill install` gives
your coding agent the instructions. An agent can then write the hook, install it, look at
the screen, read the log and try again ([Agents](https://carryseed.com/docs/agents/)).

## What is different from a real device

- No jailbreak means no jailbreak's quirks either: a tweak that works here still deserves a
  run on a real device before you publish it.
- Turning the device does not turn what CoreMotion reports (Carryseed 0.9.3): gravity stays
  as for a device held upright.
- `carryseed log` has what a process printed (`NSLog`, stderr); lines logged with `os_log`
  alone are not in it.
- The current list is Carryseed's [known issues](https://carryseed.com/docs/known-issues/).

## Next

[The loop: build, install, look](../techniques/loop.md), the tools that run on the device
itself ([Tools on the device](tools.md)), and the full guide:
[Developing tweaks](https://carryseed.com/docs/tweak-development/).
