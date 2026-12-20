---
title: "Settings that need no one else"
description: "A page in the Settings app depends on PreferenceLoader keeping up with iOS. A panel of your own does not."
sidebar_position: 6
---

A page in the Settings app depends on PreferenceLoader keeping up with iOS. A panel of your own does not.

The usual home for a tweak's settings is a page in the Settings app, added by PreferenceLoader from a plist the package installs. It is the right default where it works. It is also one more thing between your tweak and a new iOS: in our checks on iOS 27.2.1, PreferenceLoader loaded into Settings and no page appeared.

So Tumble ships the plist for systems where the page shows, and does not depend on it. Its settings are a small panel drawn by the tweak itself, opened with three taps on the Home Screen:

```objc
UITapGestureRecognizer *three = [[UITapGestureRecognizer alloc] initWithTarget:taps action:@selector(tapped:)];
three.numberOfTapsRequired = 3;
three.cancelsTouchesInView = NO;   // SpringBoard still gets its touches
three.delegate = taps;             // recognize alongside SpringBoard's own
[homeScreenWindow addGestureRecognizer:three];
```

![Tumble's panel over the Home Screen: On, the effects Pour, Lean, Scatter, Wave and Spin, Strength, Move the Dock's Apps, and Done](/img/techniques/settings-panel.jpg)

*Tumble's own panel on an iPhone 14, iOS 27.2.1, in Carryseed 0.10.16, opened with three taps on an empty part of the Home Screen.*

## Where the values live

Store them with `CFPreferences` under your own domain, and post a Darwin notification when they change so every process that reads them reloads:

```objc
CFPreferencesSetAppValue(CFSTR("effect"), (__bridge CFPropertyListRef)@2, CFSTR("dev.mtweak.tumble"));
CFPreferencesAppSynchronize(CFSTR("dev.mtweak.tumble"));
notify_post("dev.mtweak.tumble/changed");
```

One trap: preferences belong to a user. SpringBoard runs as `mobile`; a shell on the device is usually `root`. A value written from a root shell lands in root's preferences and the tweak never sees it. Write as `mobile` when you script a test.

## Put the panel where it can be seen

On a Duo the Dock stands at the side in a window of its own, above the Home Screen's window. A panel added to the Home Screen's window has to keep clear of it. Measure what is on screen rather than assuming a phone.
