---
title: "Tools on the device"
description: "An IDE, a terminal, a process viewer, a file manager and more that run on the device itself: what each is for in tweak work, and where it comes from."
sidebar_position: 5
---

An IDE, a terminal, a process viewer, a file manager and more that run on the device itself:
what each is for in tweak work, and where it comes from.

Most tweak work happens on the Mac: you write and build there and install onto the device. These
tools are for the other half, when you want to look at the device from inside it: which
processes run, where a file landed, why something crashed, or to build a tweak with no Mac at
hand. All of them are open source, and none of them is ours.

## The tools

| Tool | What it is | Project | License |
| --- | --- | --- | --- |
| **Irisin** | Package manager | [Lakr233/Irisin](https://github.com/Lakr233/Irisin) | MIT |
| **Apelin** | IDE: writes, builds and packages a tweak on the device, with an agent if you sign in to a model provider | [owngoal-dev/Apelin](https://github.com/owngoal-dev/Apelin) | MIT |
| **iGhostVT** | Terminal | [owngoal-dev/iGhostVT](https://github.com/owngoal-dev/iGhostVT) | MIT |
| **Inspector** | Process viewer: every process, its memory and processor use | [owngoal-dev/Inspector](https://github.com/owngoal-dev/Inspector) | MIT |
| **Fila** | File manager for the whole file system | [owngoal-dev/Fila](https://github.com/owngoal-dev/Fila) | MIT |
| **Xrash** | Crash reports, symbolicated | [owngoal-dev/Xrash](https://github.com/owngoal-dev/Xrash) | MIT |
| **OpenSSH** | SSH server: a shell and `scp` from the Mac | [OpenSSH](https://www.openssh.com/), packaged by [Procursus](https://github.com/ProcursusTeam/Procursus) | BSD |

Apelin, iGhostVT, Inspector, Fila and Xrash come from OwnGoal's package source,
`https://apt.owngoal.dev`. Add it in the package manager and install them like any package.
OpenSSH is in Procursus, which a rootless setup already has.

[The tutorial](../tools-tutorial.md) uses them all on one tweak, from the first build to a
crash and its fix.

## What each is for in tweak work

- **Did my tweak load, and into what?** Inspector lists the processes; a tweak that should be in
  an app is only there while that app runs.
- **Where did the files go?** Fila browses `/var/jb` (on rootless), so you can see the library
  and its filter in `Library/MobileSubstrate/DynamicLibraries`, or a preference file your tweak
  wrote.
- **Why did it crash?** Xrash opens the device's crash reports with the frames symbolicated. The
  crashed thread names the hook or the method that faulted.
- **Run a command on the device:** iGhostVT gives a shell with `apt`, `dpkg` and the core
  utilities; OpenSSH gives the same shell from your Mac, and lets `scp` copy a build over.
- **Build without a Mac:** Apelin downloads Apple's Command Line Tools onto the device and builds
  an Objective-C tweak there, from its own template, as a rootless or RootHide package.

## In Carryseed

[Carryseed](https://carryseed.com/) 0.10 and later run all of these, and its package manager is
Irisin, with OwnGoal's source offered on the first start. How to install each one there, what
was tried, and how `carryseed forward port=22` brings the SSH server to your Mac:
[Tools on the device](https://carryseed.com/docs/device-tools/) in Carryseed's guide.

## On a jailbroken device

They are made for jailbroken devices (Fila and Xrash say iOS 15 and later). We have
tried them only in Carryseed, so check each project's page for the versions it supports
([A jailbroken device](device.md) has the rest of what such a device needs).
