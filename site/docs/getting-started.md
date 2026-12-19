---
title: "Getting started: play with SpringBoard"
description: "A first hour: two small tweaks for the Home Screen, one with nothing but Xcode and one with Theos, and how to tell which way your own idea should go."
sidebar_position: 1
---

A first hour: two small tweaks for the Home Screen, one with nothing but Xcode and one with Theos, and how to tell which way your own idea should go.

SpringBoard is the process that draws the Home Screen, the Lock Screen and the Dock. It is
where most people start, because everything you do there is on screen at once. In this
tutorial you will:

1. look inside SpringBoard and list what its Home Screen is made of,
2. lean every icon, **without a hook and without Theos**,
3. make every icon half see-through, **with a hook written in Theos**,
4. and know which of the two your next idea needs.

Everything here was run as written on an iPhone Duo with iOS 27.2.1 in Carryseed 0.9.3.

![The Home Screen with every icon and widget leaning a little, each its own way](/img/springplay.jpg)

## Before you start

- A place to run tweaks: [set up Carryseed](setup/carryseed.md) (about half an hour, most of it
  downloading), or [a jailbroken device](setup/device.md).
- Xcode, for the compiler: [Set up the tools](setup/toolchain.md).
- This site's repository, for the two examples:

  ```sh
  git clone https://github.com/moderntweaks/mtweak
  cd mtweak/examples
  ```

Theos comes in at step 3; you do not need it before.

Everything here is **rootless**: in Carryseed, a device with **Settings > Packages > Rootless**; on a
jailbroken device, a rootless jailbreak. A RootHide system needs a second package of the same
tweak, which is a later step ([Rootless and RootHide](background/rootless-roothide.md)).

## Which way: with Theos or without?

A tweak changes a running program in one of two ways, and that decides the tools.

| | **Reach**: change what is there | **Hook**: change what a method does |
| --- | --- | --- |
| The idea sounds like | "make the icons lean", "tint the Dock", "add a view" | "when an icon is laid out, also…", "make this return something else" |
| How | Find the objects (views, controllers) and set their properties | Replace a method and call the original |
| Tools | **Xcode alone**: one file, one `clang` command | **Theos**: Logos makes a hook three lines |
| Breaks when | the view you look for is renamed | the method you hook is renamed or changes its arguments |
| In this tutorial | [SpringPlay](#2-reach-lean-the-icons) | [HelloIcons](#3-hook-fade-the-icons-with-theos) |

Rules of thumb:

- **Start without Theos** when the idea is about how something *looks* and the thing is
  already on screen. You can find it and change it. There is less to install, and the
  compiler's errors are about your code.
- **Use Theos** when the idea is about *when* something happens or *what* a method answers:
  you need to be called at that moment, and that is a hook. Also when you join an existing
  tweak (nearly all are Theos projects), or want its packaging.
- Many tweaks do both: hook one method to learn the moment, reach for the rest. A Theos
  project can hold any plain Objective-C, so moving from the first way to the second later
  loses nothing.

## 1. Look around

You cannot change what you cannot name. SpringBoard's classes are private, with no headers
and no documentation, so the first tweak anyone writes is one that looks. Open
[`examples/SpringPlay/SpringPlay.m`](https://github.com/moderntweaks/mtweak/blob/main/examples/SpringPlay/SpringPlay.m).
Its first half walks every view on screen and counts the classes with "Icon" in the name:

```objc
static void collect(UIView *view, NSMutableArray<UIView *> *into) {
  [into addObject:view];
  for (UIView *child in view.subviews) collect(child, into);
}

static NSArray<UIView *> *everyView(void) {
  NSMutableArray<UIView *> *views = [NSMutableArray array];
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:UIWindowScene.class]) continue;
    for (UIWindow *window in ((UIWindowScene *)scene).windows) collect(window, views);
  }
  return views;
}

static void lookAround(void) {
  NSCountedSet<NSString *> *names = [NSCountedSet set];
  for (UIView *view in everyView()) {
    NSString *name = NSStringFromClass(view.class);
    if ([name containsString:@"Icon"]) [names addObject:name];
  }
  for (NSString *name in [names.allObjects sortedArrayUsingSelector:@selector(compare:)])
    NSLog(@"SpringPlay: %lu x %@", (unsigned long)[names countForObject:name], name);
}
```

Build it and put it in:

```sh
cd SpringPlay
./build.sh
carryseed tweak install file=SpringPlay.dylib
carryseed log match=SpringPlay
```

```
"springboard" : "loaded"

SpringPlay: loaded into com.apple.springboard
SpringPlay: 4 x SBFloatingDockIconListView
SpringPlay: 58 x SBIconImageView
SpringPlay: 8 x SBIconListView
SpringPlay: 2 x SBIconScrollView
SpringPlay: 75 x SBIconView
…
```

That list is the map. `SBIconView` is one icon with its label, `SBIconListView` a page of
them, `SBFloatingDockIconListView` the Dock on this device. On another iOS or another
device the names differ; this is how you find out. Change `@"Icon"` to `@"Dock"` or
`@"Lock"` and look again.

Two things in the file are worth a second look:

- **The constructor does almost nothing.** It logs, then asks to be called back in three
  seconds on the main queue. While a constructor runs there is no app yet, no window, no
  view ([why](techniques/constructor.md)).
- **The filter**, `SpringPlay.plist`, is one line: load into `com.apple.springboard`.

## 2. Reach: lean the icons

Now that the class has a name, the second half of the same file changes it. No hook: the
views exist, and a transform is theirs to have.

```objc
static void lean(void) {
  Class iconView = NSClassFromString(@"SBIconView");
  if (!iconView) return;                       // not in this iOS: do nothing
  NSUInteger n = 0;
  for (UIView *view in everyView()) {
    if (![view isKindOfClass:iconView]) continue;
    CGFloat angle = (n++ % 2 ? 1 : -1) * 10 * M_PI / 180;
    view.transform = CGAffineTransformMakeRotation(angle);
  }
}
```

It already ran with the install above: look at the device, or

```sh
carryseed screen out=home.png
```

Every icon and widget leans ten degrees, alternating. Now play:

- Change `10` to `180` and install again. The command is the whole loop: build, install, look.
- Replace the rotation with `CGAffineTransformMakeScale(0.8, 0.8)`.
- Set `view.alpha = 0.5` instead, or `view.layer.cornerRadius`.
- Lean only the Dock's icons: walk up from each icon through `view.superview` and keep the ones
  that have an `SBFloatingDockIconListView` above them. (We have not run these four; they are yours.)

Notice what the timer at the end of the file is for: pages you scroll to bring new icon
views that were not there when `lean()` first ran, so it runs again every second. That is
the weak point of reaching: you have to come back and look. When you catch yourself adding
timers to chase something, you want the next step.

Take it out before going on:

```sh
carryseed tweak remove name=SpringPlay
```

## 3. Hook: fade the icons, with Theos

Instead of looking for icon views again and again, be there when each one lays itself out.
That is a hook, and Logos is the short way to write one. [Install Theos](setup/theos.md)
(a clone and one variable), then open
[`examples/HelloIcons/Tweak.x`](https://github.com/moderntweaks/mtweak/blob/main/examples/HelloIcons/Tweak.x):

```logos
%hook SBIconView
- (void)layoutSubviews {
  %orig;
  static BOOL said;
  if (!said) {
    said = YES;
    NSLog(@"HelloIcons: an icon laid out, %@", NSStringFromCGRect(((UIView *)self).frame));
  }
  ((UIView *)self).alpha = 0.5;
}
%end

%ctor {
  NSLog(@"HelloIcons: loaded into %@", NSBundle.mainBundle.bundleIdentifier);
}
```

`%hook SBIconView` uses the name you found in step 1. Inside it, `layoutSubviews` is now
yours: `%orig` runs SpringBoard's own, then your line runs, for every icon, every time one
is laid out. No timer, and new pages are covered because their icons lay out too.

```sh
cd ../HelloIcons
make package THEOS_PACKAGE_SCHEME=rootless FINALPACKAGE=1
carryseed tweak install file=packages/dev.mtweak.helloicons_0.0.1_iphoneos-arm64.deb
carryseed log match=HelloIcons
```

```
"springboard" : "loaded"

HelloIcons: loaded into com.apple.springboard
HelloIcons: an icon laid out, {{-69, 54}, {334, 172}}
```

The icons are half see-through. Play again:

- Move step 2's rotation into the hook: `((UIView *)self).transform = …` after `%orig`.
- Hook a second method in the same `%hook` block, and log when it is called.
- Remove `%orig` and see what an icon is without its own layout. (Then put it back.)

When you are done: `carryseed tweak remove name=HelloIcons`.

## When it does not work

| The command says | What it means | Look at |
| --- | --- | --- |
| `not loaded` | SpringBoard is up without your tweak | The filter's bundle name; that the library has an `arm64e` slice |
| `crashed` | SpringBoard ended with it twice; Carryseed took it out | `carryseed log previous=true`: the exception is in the last lines |
| `hung` | SpringBoard never came up; Carryseed took it out | Your constructor: it waits for something ([why](techniques/constructor.md)) |
| `loaded`, but nothing changes | The class or method is not the one this iOS uses | Step 1: log what is really there |

## Where to go from here

- **Understand what just happened**: [How a tweak works](background/how-tweaks-work.md) and [Hooks](background/hooks.md).
- **Reach RootHide users too**: the same library, packed a second time: [Rootless and RootHide: one tweak, two packages](background/rootless-roothide.md).
- **Make it a package** others can install: [A rootless package by hand](techniques/rootless-deb.md), or `make package` as above.
- **Give it settings**: [Settings that need no one else](techniques/settings.md).
- **Read a finished one**: [Tumble](/tweaks/tumble/) is step 2 grown up: it reaches for the same `SBIconView`s and moves them with the device's tilt and hinge. Its [source](https://github.com/moderntweaks/mtweak/blob/main/tweaks/Tumble/Tumble.m) is one file.
- **Let an agent drive**: with `carryseed mcp` a coding agent can run this whole tutorial's loop for you ([the loop](techniques/loop.md)).
- **Show what you made** on [Telegram](https://t.me/moderntweaks) or [Discord](https://discord.gg/wBMKzuYubX).
