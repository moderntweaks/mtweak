// SPDX-License-Identifier: MIT
// SpringPlay: a first tweak with no hooks and no Theos. It looks at what SpringBoard has on
// screen, says so in the log, and leans every Home Screen icon a little, each its own way.
#import <UIKit/UIKit.h>

// Every view under `view`, itself included.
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

// Step 1: what is SpringBoard made of? The classes of the views on screen with "Icon" in the name.
static void lookAround(void) {
  NSCountedSet<NSString *> *names = [NSCountedSet set];
  for (UIView *view in everyView()) {
    NSString *name = NSStringFromClass(view.class);
    if ([name containsString:@"Icon"]) [names addObject:name];
  }
  for (NSString *name in [names.allObjects sortedArrayUsingSelector:@selector(compare:)])
    NSLog(@"SpringPlay: %lu x %@", (unsigned long)[names countForObject:name], name);
}

// Step 2: change them. No hook: the views are there, and a transform is theirs to have.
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

__attribute__((constructor)) static void start(void) {
  NSLog(@"SpringPlay: loaded into %@", NSBundle.mainBundle.bundleIdentifier);
  // Nothing exists yet while this runs. Come back when the Home Screen is up.
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
    lookAround();
    lean();
    // Pages scrolled to later bring new icon views: keep them leaning too.
    [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *timer) { lean(); }];
  });
}
