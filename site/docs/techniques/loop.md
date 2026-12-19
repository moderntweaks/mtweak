---
title: "The loop: build, install, look"
description: "With Carryseed a tweak's whole test loop is three commands on a Mac, on the newest iOS, with no device at risk."
sidebar_position: 7
---

With Carryseed a tweak's whole test loop is three commands on a Mac, on the newest iOS, with no device at risk.

[Carryseed](https://carryseed.com/) runs iOS's user space on an Apple Silicon Mac. For tweak work its point is the loop: no jailbreak to wait for, no device to restore when SpringBoard will not start, and every sensor is a command.

```sh
./build.sh
carryseed tweak install file=Tumble.dylib
carryseed log bundle=com.apple.springboard match=Tumble
```

`tweak install` answers with what happened: `loaded`, `not loaded`, `crashed` or `hung`. For the last two the tweak is already removed and the Home Screen is back.

Then drive the device the way a hand would:

```sh
carryseed tilt roll=30          # lean it to the right
carryseed shake
carryseed hinge angle=95        # an iPhone Duo, part closed
carryseed screen out=now.png
```

Because each step is a command, a coding agent can run the loop too: change the file, install, take a picture, read the log, try again. Carryseed ships a skill that teaches one how ([Agents](https://carryseed.com/docs/agents/)).

## What it does not tell you

Carryseed is one iOS version on emulated hardware. A tweak that works there has passed a real SpringBoard on the newest system; it has not met an older iOS, another loader, or a real GPU and battery. Build for the lowest iOS you mean to support, look things up at run time, and say plainly what you tested on.

More in Carryseed's [tweak development guide](https://carryseed.com/docs/tweak-development).
