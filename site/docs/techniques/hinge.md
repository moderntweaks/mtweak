---
title: "Reading the hinge without needing its SDK"
description: "Look the hinge API up at run time, and one binary serves devices that fold and devices that do not."
sidebar_position: 4
---

Look the hinge API up at run time, and one binary serves devices that fold and devices that do not.

On an iPhone Duo, UIKit reports the hinge through `UIHingeInteraction` (iOS 27.1): add one to a view and its handler is called as the angle changes. A tweak that links against that class loads only where it exists. Looked up at run time, the same binary loads on iOS 15 and simply has no hinge there:

```objc
Class interaction = NSClassFromString(@"UIHingeInteraction");
SEL make = NSSelectorFromString(@"initWithUpdateHandler:");
if ([interaction instancesRespondToSelector:make]) {
  void (^update)(id, id) = ^(id which, id update) {
    id hinge = [update valueForKey:@"hinge"];
    CGFloat degrees = [[hinge valueForKey:@"angle"] doubleValue] * 180 / M_PI;  // radians
    // 180 is flat, 0 is shut
  };
  id made = ((id (*)(id, SEL, id))[interaction instanceMethodForSelector:make])([interaction alloc], make, update);
  [window addInteraction:made];
}
```

Key-value coding reads the properties, so no header is needed either. The cost is that the compiler checks nothing: test both paths.

![Left: the hinge at 110 degrees, icons toward the crease. Right: mid-shake](/img/blog/tumble-hinge-shake.jpg)

*Tumble on an iPhone Duo's inner screen in Carryseed: the hinge part closed at 110 degrees, the icons leaning toward the crease (left); and mid-shake (right).*

## Two screens, one process

A Duo's SpringBoard has a Home Screen window for the outer screen and one for the inner. The inner one is wider than tall while open, which is a simple way to tell them apart. Only the inner screen folds, so hinge effects belong there; the outer screen can still follow tilt.

## Testing angles you cannot hold steady

In Carryseed the hinge is a number:

```sh
carryseed hinge angle=95
carryseed hinge to=flat
```

So a script can step through angles and take a picture at each.
