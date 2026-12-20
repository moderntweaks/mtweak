---
title: "Do nothing in the constructor"
description: "A constructor runs under dyld's lock, before the app exists. Waiting for anything there can hang the Home Screen for good."
sidebar_position: 2
---

A constructor runs under dyld's lock, before the app exists. Waiting for anything there can hang the Home Screen for good.

The first version of a motion-driven tweak usually starts CoreMotion in its constructor. On some systems that tweak never finishes loading, and neither does SpringBoard: the process runs, takes no CPU, and answers nothing. No crash, no log.

What happens: a constructor runs on the main thread while dyld still holds its lock, because the library is in the middle of being loaded. If the constructor waits for another thread, and that thread needs anything from dyld (looking up a symbol, loading a framework lazily, formatting a log line that names an image), the two wait for each other forever.

Starting CoreMotion does exactly that: it hops to its own thread and waits for it. So does anything that calls `dispatch_sync` onto a queue you do not own.

![A time line: the process starts; dyld loads your library and holds its lock while your constructor runs, where reading settings and registering for notifications are fine and starting CoreMotion, dispatch_sync or waiting for a thread can hang SpringBoard with no crash and no log; dyld lets go; UIApplication and its windows exist; the main queue turns and your dispatch_after block does the real work.](/img/techniques/constructor.svg)

The rule that follows is short. In the constructor, set up state that needs no one else: read preferences, register for notifications. Put everything else on the main queue for later:

```objc
__attribute__((constructor)) static void start(void) {
  loadSettings();
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
    motion = [CMMotionManager new];
    [motion startDeviceMotionUpdatesToQueue:NSOperationQueue.mainQueue withHandler:^(CMDeviceMotion *m, NSError *e) {
      // ...
    }];
  });
}
```

The block runs once the main run loop is turning, which is after dyld has let go and after `UIApplication` exists. As a bonus, UIKit is ready too: windows and scenes are there to find.

## How to tell a hang from a crash

A crashed SpringBoard comes back, and after a few tries the system falls into safe mode. A hung one sits there. If your tool only asks "is the process running", a hang looks like success. Ask the process something instead. Carryseed's `tweak install` does, and reports `hung` and removes the tweak when SpringBoard runs but does not answer.
