---
title: "Hooks"
description: "A hook replaces a method or a function with yours and keeps the original callable. What the kinds are, and what they cost."
sidebar_position: 2
---

A hook replaces a method or a function with yours and keeps the original callable. What the kinds are, and what they cost.

## Objective-C methods

Objective-C looks a method up by name at the moment it is called, in a table the runtime
lets you change. Swapping an entry is the mildest hook there is, and needs no library:

```objc
#import <objc/runtime.h>

static void (*orig_layout)(id, SEL);
static void my_layout(id self, SEL _cmd) {
  orig_layout(self, _cmd);            // the original first
  // then yours
}

__attribute__((constructor)) static void start(void) {
  Method m = class_getInstanceMethod(NSClassFromString(@"SBIconView"), @selector(layoutSubviews));
  if (!m) return;                     // the class or method is not in this iOS: do nothing
  orig_layout = (void *)method_setImplementation(m, (IMP)my_layout);
}
```

Loaders offer the same as one call (`MSHookMessageEx`), and Logos writes it for you
(`%hook … %orig … %end`). All three end in the code above.

Two habits keep such hooks alive across iOS versions: look classes up by name at run time
and do nothing when they are missing, and call the original unless you mean to replace it.

## C functions

A C function has no table to change, so the hook rewrites the function's first instructions
to jump to yours, and keeps a copy of the overwritten ones so the original can still be
called. This is what `MSHookFunction` in ElleKit, Substitute and Substrate does. It is more
delicate than a method swap: it depends on the instructions at that address, on pointer
authentication on `arm64e`, and on how far away your code is.

## Swift

Swift methods that are visible to Objective-C (`@objc`, most of UIKit's surface) hook like
Objective-C methods. Pure Swift functions are C-like symbols with mangled names and are
hooked as functions, where that works at all; much of what newer system apps do is out of
easy reach for this reason.

## What a hook costs

- **It names something private.** `SBIconView` is not an interface anyone promised to keep.
  The next iOS may rename it, change its arguments or drop it.
- **It runs every time.** A hook on `layoutSubviews` runs many times a second; whatever it
  does, it does that often.
- **It stacks.** Two tweaks hooking the same method both run, in load order, each calling
  the other as "the original".

So the question before a hook is whether you need one. Tumble moves the Home Screen's icons
with none: it finds the views and sets their transforms
([Move views, hook nothing](../techniques/no-hooks.md)). A hook earns its place when you must
change what a method *returns* or *decides*, not only what is on screen.

## Finding what to hook

On your own tweak's side of the line: class and method names, as a running process shows
them. From inside a tweak, the runtime lists them (`objc_copyClassList`,
`class_copyMethodList`), and a view's `recursiveDescription` prints what is on screen.
Printing those to the log from a tweak in Carryseed is the quickest way we know to see what
an iOS version actually has.
