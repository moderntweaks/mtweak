---
title: "Tweaks before the jailbreak: how Tumble was made, and what ten agent trials showed"
description: "Developing a tweak for the newest iOS on a Mac, with no jailbroken phone: the loop, the two commands that answer the hard question, how Tumble was built without knowing SpringBoard, and ten trials with a coding agent."
slug: tweaks-before-the-jailbreak
date: 2026-12-18T20:00
---

A tweak for an iOS that has no jailbreak sounds like work for nobody. This post is about
why it is not: how far you get on a Mac alone, what the tools here do, how the first tweak
on this site was made, and what happened when we handed ten small tasks to a coding agent.

All of it is for fun and for learning.

<!-- truncate -->

<div className="mt-video">
  <iframe src="https://www.youtube-nocookie.com/embed/OD_8J5LhfQ4" title="Use Carryseed to develop tweaks for iPhone Duo" loading="lazy" allow="accelerometer; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowFullScreen></iframe>
</div>

The video shows the whole of it in a few minutes ([on YouTube](https://youtu.be/OD_8J5LhfQ4)); the rest of this post is the long version.

## The order used to be: jailbreak first

For years the order was fixed. An iOS comes out; some time later, perhaps, a jailbreak; and
only then does anybody start on tweaks for it. So a newly jailbroken system has little to
install at first, and tweak authors work one or two versions behind, on a phone they dare
not update.

Each step also had its own price:

- **A device.** A jailbroken phone, which the newest iOS mostly does not allow.
- **The loop.** A cable, a package, a respring, a log. When SpringBoard does not come back,
  safe mode, or worse.
- **Knowledge.** Which class draws that button? Which method to hook? Class dumps, a
  disassembler, and years of habit.

[Carryseed](https://carryseed.com/) takes away the first two. It runs the user space of the
newest iOS on an Apple Silicon Mac, with rootless and RootHide packages and a tweak loader
as settings of a device. A tweak that hangs SpringBoard is taken out again; no phone is at
risk, because there is no phone. We think it can become a platform for tweak development,
and Modern Tweaks is our attempt to make that easy for anyone.

The third, knowledge, is what the tools on this site are for.

![The loop: write, install, look; then package, the source, a jailbroken device](/img/blog/agents-loop.svg)

## The loop on a Mac

`mtweak` is a command on npm. It needs Xcode's iOS SDK and nothing else: no Theos, no
package manager on the Mac.

```sh
npx mtweak new MyTweak        # a tweak in one file, with a filter and a control file
npx mtweak install            # build, sign, put it into the Carryseed device, reopen the app
npx mtweak package            # rootless and RootHide packages from the same source
```

`install` ends with one word about what happened: `loaded`, `crashed`, `hung` or
`not loaded`. That word is most of the loop. A tweak that crashes its app says so in
seconds, with the log beside it, and the next try is one command away. `hung` is there
because of a trial described below: an app that is alive but answers nothing looks loaded
from outside, so `mtweak` now asks the app a question and waits for the answer.

`package` takes well under a second and makes both packages, so a tweak that works in
Carryseed is a file you can put in a source the same minute.

## The hard question: who draws this?

Two commands look into the running app. They need a small helper in the device
(`npx mtweak setup` installs it), and they read only at run time: nothing is dumped ahead,
nothing is taken apart.

**`mtweak inspect`** prints the views of the app in front: each one's class, where it is
on the screen, the text or image it shows, the view controller it belongs to, the gestures
on it and the actions they send. You can ask from the other side too:

```sh
npx mtweak inspect --text "Today"     # the views that show this text
npx mtweak inspect --at 784,120       # the view at this point of the screen
npx mtweak inspect --class Icon       # views whose class name has this in it
```

**`mtweak classes`** takes a class and prints its methods and properties with their types,
or searches class names, the app's own first:

```sh
npx mtweak classes SBIconView
npx mtweak classes --method setHighlighted
```

Between them they answer what used to take a class dump and a long evening: this thing on
the screen is that class, owned by that controller, and these are the methods you could
change. They do not answer everything. A view drawn by SwiftUI has classes with long
generated names and little to hook, and some of what you see is no view at all, but a layer
UIKit hangs beside one. `inspect` marks those ("by its layer only"), and the
[technique notes](/docs/) say what worked for each.

## How Tumble was made

[Tumble](/tweaks/tumble/) makes the Home Screen's icons follow how the device is held.
Tilt it and they pour to the low side, or lean, scatter, ripple or spin. On an iPhone Duo
the hinge moves them too, toward the crease as it closes. Since 1.0.2 a shake throws them
apart and they spring back.

![Left: the Home Screen at rest. Right: tilted 30 degrees, icons and widgets poured to the right](/img/blog/tumble-tilt.jpg)

Its author knew nothing of SpringBoard's classes at the start, nor what an iPhone Duo has
inside. A coding agent wrote it, in Carryseed, with the loop above. What it
needed to find out was short:

- The icons are `SBIconView`s, in windows of two classes (the Home Screen's and the
  floating Dock's). `inspect` shows that at once.
- Nothing needs to be hooked. A view's `transform` can be set from outside, and the Home
  Screen leaves it alone. So Tumble is one file that reads device motion twenty times a
  second and sets transforms, with a spring.
- Pages clip their icons. An icon that leaves its page disappears at the page's edge, so
  clipping goes off while icons are out of place and on again when they are back.
- A constructor must not touch UIKit or CoreMotion. SpringBoard has not started yet when a
  tweak loads into it, and a tweak that waits for either there can stop it from starting.
  Tumble waits two seconds first. A mistake of this kind costs a restart of the device in
  Carryseed, and nothing else.

![Left: the hinge at 110 degrees, icons toward the crease. Right: mid-shake](/img/blog/tumble-hinge-shake.jpg)

The hinge was the part no phone on a desk could have given us: the angle comes from a
sensor that only a foldable has, and Carryseed's Hinge slider moves it by hand, a degree at
a time. The same holds for tilt and shake, which are a slider and a button there.

The shake came from a question while recording a video: the Shake button did nothing you
could see. It did what it says (0.7 seconds, up to 2.5 g from side to side), but Tumble
read only gravity. Now more than 1.3 g on top of gravity counts as a shake. That threshold
has only ever met Carryseed's shake; whether a walk with a real phone in a pocket sets it
off, we do not know yet.

## Ten trials with an agent

`mtweak` carries a skill for coding agents (`npx mtweak skill install`). With it the work
goes like this: you open the page you want changed in Carryseed, say what should be
different, and the agent looks with `inspect`, reads with `classes`, writes a hook,
installs it, looks at the screen and tries again.

Whether that works is a question of fact, so we tried. Ten times, a fresh agent (Sonnet)
that had the skill and nothing else, and one request each.

![Six done whole, three in part, one failed](/img/blog/agents-trials.svg)

Six came out whole: a text in Notes changed, the names under the icons hidden, the
stopwatch's digits red with a question before Start, round icons with a double tap that
opens Safari, Calendar's circle for today blue with the search button gone, two tiles
hidden in Reminders.

Three came out in part. In Settings, which is SwiftUI, the row went away and a band of
empty space stayed. In Notes the page turned yellow, but a double tap on a button that
opens its menu at the first touch cannot be had. In Music the agent hid the tab labels and
refused the other half of the request, playing subscriber things without paying, because
the skill says so: nothing on this site gets around a payment or a protection.

One failed. Asked to take the glass plate off the Dock, the agent installed eleven times
and never found the plate, because the plate is no subview of anything.

The [full table](/docs/agent/) has the requests, the number of installs and the minutes.
Read it for what it is: a handful of tasks, Apple's own apps, one model, each run once.

What the trials were really for is what they changed:

- After the double tap that the agent could not perform, Carryseed 0.9.8 got
  `carryseed tap count=2`.
- After the round that hung Reminders and was reported as `loaded`, `mtweak install` got
  `hung`.
- After the Dock, `mtweak inspect` shows views that hang by their layer only, and the app
  template got `layerViews()`. With that the plate comes off in one hook.

So the honest summary is not that a tweak is a wish away. Making one got much simpler:
changes of color, text and visibility, and a confirmation before an action, mostly come out
at the first or second try now, by somebody who has never seen a class dump. Deep SwiftUI
layouts and the insides of the system still stop it, and you still have to look at the
result yourself.

## What is left for the day a jailbreak arrives

A tweak built and tried this way is not finished, but most of it is. What a Mac cannot
tell you:

- **The real device.** Its speed, its sensors, its screen. Carryseed's motion is a slider.
- **What does not run in Carryseed.** Anything behind an Apple Account, FairPlay, or
  hardware that is not there.
- **The loader and its neighbors.** Another tweak in the same process, a different
  injection library, a different root layout than the two we package for.

Tumble itself is the example: it installs from the source with Sileo in Carryseed, rootless
on an iPhone Duo and RootHide on an iPhone 14, and it has never run on a jailbroken phone.
If you have one, the source is `https://mtweak.dev/repo/`, and we would like to
[hear what happened](https://github.com/moderntweaks/mtweak/issues).

## Try it

```sh
brew install --cask everettjf/tap/carryseed    # iOS on your Mac
npx mtweak setup                               # the helper, into a device set up for tweaks
npx mtweak skill install                       # the skill, for your coding agent
```

Then open an app, and say what should change. The [agent page](/docs/agent/) has the steps,
and [the docs](/docs/) have the background if you would rather write the hook yourself.

Everything here is one [repository](https://github.com/moderntweaks/mtweak) under the MIT
license. Carryseed is [its own project](https://github.com/everettjf/carryseed), and none
of this would exist without [iDroid](https://github.com/tiann/iDroid), which Carryseed
started from before it was reworked and trimmed for the Mac. If this is useful to you, a
star for Carryseed helps.
