---
title: "Move views, leave the layout alone"
description: "Find the views, set their transforms, put them back. A tweak that hooks nothing has far less to break on the next iOS."
sidebar_position: 3
---

Find the views, set their transforms, put them back. A tweak that hooks nothing has far less to break on the next iOS.

Hooks are how tweaks change behavior, and every hook is a bet that a private method keeps its name, its arguments and its meaning. Visual tweaks often do not need to make that bet. The Home Screen is a tree of views; a tweak living in SpringBoard can walk it.

Tumble finds icons by class name and touches one property:

```objc
static void collect(UIView *view, Class icon, NSMutableArray<UIView *> *into) {
  if ([view isKindOfClass:icon]) { [into addObject:view]; return; }
  for (UIView *sub in view.subviews) collect(sub, icon, into);
}

Class icon = NSClassFromString(@"SBIconView");
// for each SBHomeScreenWindow: collect(window, icon, icons);
// then: view.transform = ...;
```

![Left: the Home Screen at rest. Right: tilted 30 degrees, icons and widgets poured to the right by their transforms alone](/img/blog/tumble-tilt.jpg)

*Tumble on an iPhone Duo in Carryseed: at rest, and tilted 30 degrees. Every icon has moved; SpringBoard's layout has not.*

Why `transform` and not `frame` or `center`: SpringBoard lays icons out by setting their centers, and it does so whenever it likes. A transform sits on top of that. Layout keeps working, your effect keeps showing, and setting the transform back to identity undoes everything you did. Because `center` ignores the transform, it also tells you where the icon rests, which is what an effect wants to compute from.

Three details that cost time:

- **Clipping.** Pages clip their icons. An icon that slides past its page's edge is cut off unless you turn `clipsToBounds` off on its ancestors while it is out of place, and back on after.
- **Pages you cannot see.** Icons of the neighboring pages are in the tree too, positioned off screen. Move only the ones whose resting place is inside the window, or the next page's labels drift into view.
- **Views that arrive later.** Windows and pages come and go. A slow timer that looks again is cruder than a hook on "page did appear" and survives every release.

If `NSClassFromString` returns nil one day, the tweak does nothing, which is the right way to fail.
