---
title: "Modern Tweaks, and a tweak that follows your hand"
description: "Why this site exists, what is on it today, and Tumble: icons that pour toward the crease as an iPhone Duo closes."
slug: modern-tweaks
date: 2026-12-18
---

Modern Tweaks starts today with three things: docs on making tweaks for current iOS, a
package source built in the open, and one tweak, Tumble.

<!-- truncate -->

<div className="mt-video">
  <iframe src="https://www.youtube-nocookie.com/embed/OD_8J5LhfQ4" title="Use Carryseed to develop tweaks for iPhone Duo" loading="lazy" allow="accelerometer; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowFullScreen></iframe>
</div>

## Why

Tweak development has had a waiting problem. The newest iOS has no jailbreak for a long
time, so tweaks are written for an iOS that is one or two versions behind, on a device you
dare not update, with a loop that risks the device each time SpringBoard does not come back.

[Carryseed](https://carryseed.com/) changes the first half of that: it runs the newest
iOS's user space on a Mac, where packages and a tweak loader are settings and a tweak that
hangs SpringBoard is simply taken out again. Modern Tweaks is the other half: what you need
to know to use that, written down as we find it out, and a place to publish what comes of it.

## What is here

- **[Docs](/docs/)**: setting up (Xcode alone is enough), the background (how a tweak gets
  into a process, hooks, rootless packages), and technique notes from things we built.
- **[A package source](/repo/)**: `https://mtweak.dev/repo/`, for Sileo and Zebra. Every
  package on it is built by CI from this site's public repository.
- **[A directory](/tweaks/)** of open-source tweaks, ours and others', with what we saw
  when we tried each.

## Tumble

[Tumble](/tweaks/tumble/) makes the Home Screen's icons follow how the device is held: tilt
it and they pour to the low side, lean, scatter, ripple or spin. On an iPhone Duo's inner
screen the hinge leads: as it closes, icons from both halves move toward the crease.

It is one Objective-C file, hooks nothing, and was developed entirely in Carryseed on iOS
27.2.1: iPhone Duo, iPhone 14 and iPad mini. It has not yet run on a jailbroken device. If
you try it on one, [tell us](https://github.com/moderntweaks/mtweak/issues).

## What is next

More techniques as we need them, more tweaks, and tests on real devices. The site, its
packages and its tools are [one repository](https://github.com/moderntweaks/mtweak) under the
MIT license; corrections and tweaks are welcome there.
