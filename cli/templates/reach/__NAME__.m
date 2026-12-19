// __NAME__: finds views that are on screen and changes them. No hooks.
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

// Look: the classes on screen with WORD in the name, counted. Read them with `mtweak install --log`.
static void lookAround(NSString *word) {
  NSCountedSet<NSString *> *names = [NSCountedSet set];
  for (UIView *view in everyView()) {
    NSString *name = NSStringFromClass(view.class);
    if ([name containsString:word]) [names addObject:name];
  }
  for (NSString *name in [names.allObjects sortedArrayUsingSelector:@selector(compare:)])
    NSLog(@"__NAME__: %lu x %@", (unsigned long)[names countForObject:name], name);
}

// Change: every view of one class. SBIconView is a Home Screen icon; use the names lookAround gave you.
static void change(void) {
  Class wanted = NSClassFromString(@"SBIconView");
  if (!wanted) return;                         // not in this iOS or this app: do nothing
  NSUInteger n = 0;
  for (UIView *view in everyView()) {
    if (![view isKindOfClass:wanted]) continue;
    CGFloat angle = (n++ % 2 ? 1 : -1) * 10 * M_PI / 180;
    view.transform = CGAffineTransformMakeRotation(angle);
  }
}

__attribute__((constructor)) static void start(void) {
  NSLog(@"__NAME__: loaded into %@", NSBundle.mainBundle.bundleIdentifier);
  // Nothing exists yet while a constructor runs: come back when the app is up.
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
    lookAround(@"Icon");
    change();
    // Views that appear later were not there the first time.
    [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *timer) { change(); }];
  });
}
