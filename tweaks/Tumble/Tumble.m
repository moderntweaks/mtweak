// SPDX-License-Identifier: MIT
// Tumble: the Home Screen's icons follow how the device is held. Tilt an iPhone or an iPad
// and they pour to the low side, lean, scatter, ripple or spin; on an iPhone Duo the hinge
// moves them too, toward the crease as it closes. Five effects, chosen in Settings > Tumble.
//
// No hook. Icons are found by walking SpringBoard's Home Screen and Dock windows and only
// their transforms are set, so SpringBoard's own layout stays its own. Its settings are a
// panel of its own (tap the Home Screen three times), and a page in Settings where
// PreferenceLoader adds one (it does not on iOS 27). The device's tilt
// comes from CoreMotion's device motion, the hinge from UIKit's UIHingeInteraction (iOS 27.1,
// looked up at run time: the tweak builds with, and loads on, systems without it).
#import <UIKit/UIKit.h>
#import <CoreMotion/CoreMotion.h>
#import <objc/runtime.h>
#import <notify.h>

static CFStringRef const kDomain = CFSTR("dev.mtweak.tumble");
static const char kWatched;

typedef NS_ENUM(NSInteger, Effect) { EffectPour, EffectLean, EffectScatter, EffectWave, EffectSpin, EffectCount };

// Settings: the panel's, kept in the preferences domain dev.mtweak.tumble.
static BOOL enabled = YES, withDock = YES, useHinge = YES;
static Effect effect = EffectPour;
static CGFloat strength = 1;

// What moves the icons. fold: 0 flat (or no hinge) to 1 closed as far as the inner screen
// stays on. gravity: the device's, on its own axes (x to its right, y to its top), g.
static CGFloat fold;
static BOOL hinged;  // this device has a hinge, and it has reported
static CGPoint gravity;
static CMMotionManager *motion;
static NSTimer *settle;
static NSHashTable<UIView *> *unclipped;  // clipping turned off while icons are out of place
static CGFloat lastTilt = 2;

static void collect(UIView *view, Class icon, NSMutableArray<UIView *> *into) {
  if ([view isKindOfClass:icon]) {
    [into addObject:view];
    return;
  }
  for (UIView *sub in view.subviews) collect(sub, icon, into);
}

static BOOL inDock(UIView *view, UIWindow *window) {
  for (UIView *up = view; up && up != window; up = up.superview)
    if ([NSStringFromClass(up.class) containsString:@"Dock"]) return YES;
  return [NSStringFromClass(window.class) containsString:@"Dock"];
}

// Gravity along the screen's own "right", as the interface is turned: how far the device
// leans to that side, about -1 to 1.
static CGFloat tiltOf(UIWindow *window) {
  switch (window.windowScene.interfaceOrientation) {
    case UIInterfaceOrientationPortraitUpsideDown: return -gravity.x;
    case UIInterfaceOrientationLandscapeRight: return -gravity.y;  // the device's top to the left
    case UIInterfaceOrientationLandscapeLeft: return gravity.y;
    default: return gravity.x;
  }
}

static CGFloat noise(CGPoint p, CGFloat salt) {  // -1 to 1, the same for an icon every time
  CGFloat v = sin(p.x * 12.9898 + p.y * 78.233 + salt * 37.719) * 43758.5453;
  return (v - floor(v)) * 2 - 1;
}

// An icon's transform. away: its rest position from the line the icons sink to (the crease, or
// the low edge), reach: that as 0 to 1, a: how far the effect is on, 0 to 1.
static CGAffineTransform transformFor(Effect which, CGPoint rest, CGFloat away, CGFloat reach, CGFloat a) {
  CGFloat toward = away > 0 ? -1 : 1, s = a * strength;
  CGFloat wobble = 0.6 + 0.4 * sin(rest.y * 0.07 + rest.x * 0.03);
  CGAffineTransform t = CGAffineTransformIdentity;
  switch (which) {
    case EffectPour: {  // down the slope, the near icons all the way, with a tilt and a little shrinking
      CGFloat k = MIN(s, 1.15);
      t = CGAffineTransformMakeTranslation(-away * k * (0.92 - 0.25 * reach), 18 * k * reach * wobble);
      t = CGAffineTransformRotate(t, toward * 0.42 * k * wobble);
      CGFloat size = 1 - 0.22 * MIN(k, 1);
      return CGAffineTransformScale(t, size, size);
    }
    case EffectLean:  // they stay in place and hang to the low side
      t = CGAffineTransformMakeTranslation(toward * 12 * s, 4 * s);
      return CGAffineTransformRotate(t, toward * 0.6 * s * (0.75 + 0.25 * wobble));
    case EffectScatter:  // knocked about, each its own way
      t = CGAffineTransformMakeTranslation(noise(rest, 1) * 46 * s + toward * 14 * s, noise(rest, 2) * 46 * s);
      t = CGAffineTransformRotate(t, noise(rest, 3) * 0.9 * s);
      return t;
    case EffectWave: {  // a ripple that travels across the screen as the tilt changes
      CGFloat phase = rest.x * 0.021 + rest.y * 0.009 + a * 2 * M_PI * toward;
      t = CGAffineTransformMakeTranslation(0, sin(phase) * 22 * s);
      return CGAffineTransformRotate(t, cos(phase) * 0.18 * s);
    }
    case EffectSpin: {  // a half turn each, the far ones later
      CGFloat turn = MAX(0, MIN(1, a * 1.5 - 0.5 * reach));
      t = CGAffineTransformMakeRotation(toward * M_PI * turn * MIN(strength, 1.2));
      CGFloat size = 1 - 0.18 * sin(M_PI * turn);
      return CGAffineTransformScale(t, size, size);
    }
    default: return t;
  }
}

// Returns whether the window's icons are out of place now.
static BOOL arrange(UIWindow *window, Class icon, BOOL animated) {
  CGFloat width = window.bounds.size.width, sink, span, a;
  // An open Duo's inner screen is the wide one; while its hinge is part closed, that leads.
  if (enabled && useHinge && hinged && fold > 0 && width > window.bounds.size.height) {
    a = fold, sink = width / 2, span = width / 2;
  } else {
    CGFloat tilt = enabled ? tiltOf(window) : 0;
    // Still within a few degrees of level; all the way on at about 35 degrees.
    a = MAX(0, MIN(1, (fabs(tilt) - 0.07) / 0.5));
    // The low edge, a little in from it: the icons pile up on the screen, not off it.
    sink = tilt > 0 ? width - 44 : 44, span = width;
  }
  NSMutableArray<UIView *> *icons = [NSMutableArray array];
  collect(window, icon, icons);
  for (UIView *view in icons) {
    // Where the icon rests (its center ignores the transform set here).
    CGPoint rest = [view.superview convertPoint:view.center toView:window];
    CGAffineTransform t = CGAffineTransformIdentity;
    BOOL moved = a > 0 && rest.x >= 0 && rest.x <= width && (withDock || !inDock(view, window));
    if (moved) {
      CGFloat away = rest.x - sink;
      t = transformFor(effect, rest, away, MIN(fabs(away) / span, 1), a);
      // The Home Screen clips what leaves a page (an open Duo's halves, a page's edge): off
      // until the icons are back.
      for (UIView *up = view.superview; up && up != window; up = up.superview) {
        if (!up.clipsToBounds) continue;
        up.clipsToBounds = NO;
        [unclipped addObject:up];
      }
    }
    if (CGAffineTransformEqualToTransform(view.transform, t)) continue;
    if (!animated) {
      view.transform = t;
      continue;
    }
    CGFloat reach = moved ? MIN(fabs(rest.x - sink) / span, 1) : 0;
    [UIView animateWithDuration:0.5 delay:0.08 * reach usingSpringWithDamping:0.62 initialSpringVelocity:0.4
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                     animations:^{ view.transform = t; } completion:nil];
  }
  return a > 0;
}

static BOOL moving;  // some window's icons are out of place
static BOOL active(void) { return moving; }

static BOOL jolting;  // a shake has thrown the icons; they are on their way out
static CFAbsoluteTime lastJolt;

static void arrangeAll(BOOL animated) {
  Class icon = NSClassFromString(@"SBIconView");
  if (!icon || jolting) return;
  BOOL any = NO;
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:UIWindowScene.class]) continue;
    for (UIWindow *window in ((UIWindowScene *)scene).windows) {
      NSString *kind = NSStringFromClass(window.class);
      if (window.hidden) continue;
      if ([kind isEqualToString:@"SBHomeScreenWindow"] || [kind isEqualToString:@"SBFloatingDockWindow"]) any |= arrange(window, icon, animated);
    }
  }
  moving = any;
  if (!active() && unclipped.count) {
    // At rest again: once the icons have sprung back, the pages clip as they did.
    NSArray<UIView *> *views = unclipped.allObjects;
    [unclipped removeAllObjects];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.9 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
      for (UIView *view in views) {
        if (active()) [unclipped addObject:view];
        else view.clipsToBounds = YES;
      }
    });
  }
}

static void attachTaps(UIWindow *window);

// Each Home Screen window, once: the three taps that open the panel and, where UIKit has a
// hinge to report (a Duo), an interaction for it.
static void watchWindows(void) {
  Class interaction = NSClassFromString(@"UIHingeInteraction");
  if (![interaction instancesRespondToSelector:NSSelectorFromString(@"initWithUpdateHandler:")]) interaction = Nil;
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:UIWindowScene.class]) continue;
    for (UIWindow *window in ((UIWindowScene *)scene).windows) {
      if (![NSStringFromClass(window.class) isEqualToString:@"SBHomeScreenWindow"]) continue;
      if (objc_getAssociatedObject(window, &kWatched)) continue;
      objc_setAssociatedObject(window, &kWatched, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
      attachTaps(window);
      if (!interaction) continue;
      void (^update)(id, id) = ^(id which, id update) {
        id hinge = [update valueForKey:@"hinge"];
        if (!hinge) return;
        CGFloat degrees = [[hinge valueForKey:@"angle"] doubleValue] * 180 / M_PI;  // radians
        // Flat down to 165 degrees: at rest. From there to 40: all the way.
        CGFloat now = MAX(0, MIN(1, (165 - degrees) / 125));
        if (hinged && fabs(now - fold) < 0.004) return;
        hinged = YES, fold = now;
        arrangeAll(YES);
      };
      id made = ((id (*)(id, SEL, id))[interaction instanceMethodForSelector:NSSelectorFromString(@"initWithUpdateHandler:")])(
          [interaction alloc], NSSelectorFromString(@"initWithUpdateHandler:"), update);
      if (made) [window addInteraction:made];
    }
  }
}

static id setting(NSString *key) { return CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key, kDomain)); }

static void loadSettings(void) {
  CFPreferencesAppSynchronize(kDomain);
  id v;
  enabled = (v = setting(@"enabled")) ? [v boolValue] : YES;
  withDock = (v = setting(@"dock")) ? [v boolValue] : YES;
  useHinge = (v = setting(@"hinge")) ? [v boolValue] : YES;
  effect = (v = setting(@"effect")) ? MAX(0, MIN(EffectCount - 1, [v integerValue])) : EffectPour;
  strength = (v = setting(@"strength")) ? MAX(0.2, MIN(1.5, [v doubleValue])) : 1;
  NSLog(@"Tumble: %@, effect %ld, strength %.2f", enabled ? @"on" : @"off", (long)effect, strength);
}

// ---- The panel: three taps on the Home Screen ----

@interface TumblePanel : UIView
@end

static TumblePanel *panel;

static void save(NSString *key, id value) {
  CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, kDomain);
  CFPreferencesAppSynchronize(kDomain);
  loadSettings();
  arrangeAll(YES);
}

@implementation TumblePanel

- (UIView *)row:(NSString *)title control:(UIView *)control {
  UILabel *label = [UILabel new];
  label.text = title;
  label.font = [UIFont systemFontOfSize:16];
  UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[label, control]];
  row.distribution = UIStackViewDistributionEqualSpacing;
  row.alignment = UIStackViewAlignmentCenter;
  return row;
}

- (UISwitch *)toggle:(BOOL)on action:(SEL)action {
  UISwitch *toggle = [UISwitch new];
  toggle.on = on;
  [toggle addTarget:self action:action forControlEvents:UIControlEventValueChanged];
  return toggle;
}

- (instancetype)init {
  if (!(self = [super initWithFrame:CGRectZero])) return nil;
  self.translatesAutoresizingMaskIntoConstraints = NO;
  self.layer.cornerRadius = 26;
  self.layer.cornerCurve = kCACornerCurveContinuous;
  self.clipsToBounds = YES;
  UIVisualEffectView *glass = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]];
  glass.translatesAutoresizingMaskIntoConstraints = NO;
  [self addSubview:glass];

  UILabel *title = [UILabel new];
  title.text = @"Tumble";
  title.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
  UIButton *done = [UIButton buttonWithType:UIButtonTypeSystem];
  [done setTitle:@"Done" forState:UIControlStateNormal];
  done.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
  [done addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
  UIStackView *head = [[UIStackView alloc] initWithArrangedSubviews:@[title, done]];
  head.distribution = UIStackViewDistributionEqualSpacing;

  UISegmentedControl *effects = [[UISegmentedControl alloc] initWithItems:@[@"Pour", @"Lean", @"Scatter", @"Wave", @"Spin"]];
  effects.selectedSegmentIndex = effect;
  effects.apportionsSegmentWidthsByContent = YES;
  [effects setTitleTextAttributes:@{NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightMedium]} forState:UIControlStateNormal];
  [effects addTarget:self action:@selector(effect:) forControlEvents:UIControlEventValueChanged];

  UISlider *slider = [UISlider new];
  slider.minimumValue = 0.2, slider.maximumValue = 1.5, slider.value = strength;
  [slider addTarget:self action:@selector(strength:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside];
  [slider.widthAnchor constraintEqualToConstant:170].active = YES;

  UILabel *hint = [UILabel new];
  hint.text = hinged ? @"Tilt the device to a side, or part close it." : @"Tilt the device to the left or the right.";
  hint.font = [UIFont systemFontOfSize:13];
  hint.textColor = UIColor.secondaryLabelColor;
  hint.numberOfLines = 0;

  NSMutableArray<UIView *> *rows = [@[head, [self row:@"On" control:[self toggle:enabled action:@selector(enabled:)]], effects,
                                      [self row:@"Strength" control:slider],
                                      [self row:@"Move the Dock's Apps" control:[self toggle:withDock action:@selector(dock:)]]] mutableCopy];
  if (hinged) [rows addObject:[self row:@"Follow the Hinge" control:[self toggle:useHinge action:@selector(hinge:)]]];
  [rows addObject:hint];
  UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:rows];
  stack.axis = UILayoutConstraintAxisVertical;
  stack.spacing = 14;
  stack.translatesAutoresizingMaskIntoConstraints = NO;
  [glass.contentView addSubview:stack];
  [NSLayoutConstraint activateConstraints:@[
    [glass.topAnchor constraintEqualToAnchor:self.topAnchor], [glass.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
    [glass.leadingAnchor constraintEqualToAnchor:self.leadingAnchor], [glass.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    [stack.topAnchor constraintEqualToAnchor:self.topAnchor constant:18], [stack.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-18],
    [stack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:20], [stack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-20],
  ]];
  return self;
}

- (void)enabled:(UISwitch *)sender { save(@"enabled", @(sender.on)); }
- (void)dock:(UISwitch *)sender { save(@"dock", @(sender.on)); }
- (void)hinge:(UISwitch *)sender { save(@"hinge", @(sender.on)); }
- (void)effect:(UISegmentedControl *)sender { save(@"effect", @(sender.selectedSegmentIndex)); }
- (void)strength:(UISlider *)sender { save(@"strength", @(sender.value)); }

- (void)close {
  panel = nil;
  [UIView animateWithDuration:0.2 animations:^{ self.alpha = 0; } completion:^(BOOL finished) { [self removeFromSuperview]; }];
}

@end

// The panel opens on a Home Screen window, or closes if it is open.
static void togglePanel(UIView *host) {
  if (panel) {
    [panel close];
    return;
  }
  if (!host) return;
  // Clear of a Dock that stands at a side in a window of its own (a Duo's), which would cover it.
  CGFloat left = 0, right = host.bounds.size.width;
  Class list = NSClassFromString(@"SBFloatingDockIconListView");
  UIWindow *own = [host isKindOfClass:UIWindow.class] ? (UIWindow *)host : host.window;
  for (UIWindow *window in own.windowScene.windows) {
    if (!list || window.hidden || ![NSStringFromClass(window.class) isEqualToString:@"SBFloatingDockWindow"]) continue;
    NSMutableArray<UIView *> *docks = [NSMutableArray array];
    collect(window, list, docks);
    for (UIView *dock in docks) {
      CGRect at = [dock convertRect:dock.bounds toView:host];
      if (at.size.height <= at.size.width || CGRectIsEmpty(CGRectIntersection(at, host.bounds))) continue;
      if (CGRectGetMidX(at) > CGRectGetMidX(host.bounds)) right = MIN(right, CGRectGetMinX(at) - 8);
      else left = MAX(left, CGRectGetMaxX(at) + 8);
    }
  }
  panel = [TumblePanel new];
  panel.alpha = 0;
  [host addSubview:panel];
  [NSLayoutConstraint activateConstraints:@[
    [panel.centerXAnchor constraintEqualToAnchor:host.leadingAnchor constant:(left + right) / 2],
    [panel.centerYAnchor constraintEqualToAnchor:host.centerYAnchor],
    [panel.widthAnchor constraintEqualToConstant:MIN(right - left - 24, 380)],
  ]];
  [UIView animateWithDuration:0.2 animations:^{ panel.alpha = 1; }];
}

// The Home Screen window in use: the widest one showing (an open Duo's inner screen).
static UIWindow *homeWindow(void) {
  UIWindow *best = nil;
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState != UISceneActivationStateForegroundActive) continue;
    for (UIWindow *window in ((UIWindowScene *)scene).windows) {
      if (window.hidden || ![NSStringFromClass(window.class) isEqualToString:@"SBHomeScreenWindow"]) continue;
      if (!best || window.bounds.size.width > best.bounds.size.width) best = window;
    }
  }
  return best;
}

@interface TumbleTaps : NSObject <UIGestureRecognizerDelegate>
@end

@implementation TumbleTaps

// Three taps on a Home Screen window.
- (void)tapped:(UITapGestureRecognizer *)taps { togglePanel(taps.view); }

// With SpringBoard's own recognizers, and not for touches on the panel itself.
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)one shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other { return YES; }
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)one shouldReceiveTouch:(UITouch *)touch { return !panel || ![touch.view isDescendantOfView:panel]; }

@end

static TumbleTaps *taps;

static void attachTaps(UIWindow *window) {
  if (!taps) taps = [TumbleTaps new];
  UITapGestureRecognizer *three = [[UITapGestureRecognizer alloc] initWithTarget:taps action:@selector(tapped:)];
  three.numberOfTapsRequired = 3;
  three.cancelsTouchesInView = NO;
  three.delegate = taps;
  [window addGestureRecognizer:three];
}

// A shake: every icon is thrown its own way, a short way, and springs back to where the tilt
// (or nothing) has it.
static void jolt(void) {
  Class icon = NSClassFromString(@"SBIconView");
  if (!icon || !enabled || jolting) return;
  NSMutableArray<UIView *> *icons = [NSMutableArray array];
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:UIWindowScene.class]) continue;
    for (UIWindow *window in ((UIWindowScene *)scene).windows) {
      NSString *kind = NSStringFromClass(window.class);
      if (window.hidden) continue;
      if (![kind isEqualToString:@"SBHomeScreenWindow"] && ![kind isEqualToString:@"SBFloatingDockWindow"]) continue;
      NSMutableArray<UIView *> *here = [NSMutableArray array];
      collect(window, icon, here);
      for (UIView *view in here) {
        CGPoint rest = [view.superview convertPoint:view.center toView:window];
        if (rest.x < 0 || rest.x > window.bounds.size.width || (!withDock && inDock(view, window))) continue;
        for (UIView *up = view.superview; up && up != window; up = up.superview) {
          if (!up.clipsToBounds) continue;
          up.clipsToBounds = NO;
          [unclipped addObject:up];
        }
        [icons addObject:view];
      }
    }
  }
  if (!icons.count) return;
  jolting = YES;
  lastJolt = CFAbsoluteTimeGetCurrent();
  CGFloat far = 46 * MAX(0.4, strength);
  for (UIView *view in icons) {
    CGFloat dx = ((CGFloat)arc4random_uniform(2001) / 1000 - 1) * far, dy = ((CGFloat)arc4random_uniform(2001) / 1000 - 1) * far;
    CGFloat turn = ((CGFloat)arc4random_uniform(2001) / 1000 - 1) * 0.5;
    CGAffineTransform thrown = CGAffineTransformRotate(CGAffineTransformTranslate(view.transform, dx, dy), turn);
    [UIView animateWithDuration:0.16 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                     animations:^{ view.transform = thrown; } completion:nil];
  }
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
    jolting = NO;
    moving = YES;  // out of place until arranged: the pages clip again once they are back
    arrangeAll(YES);
  });
}

__attribute__((constructor)) static void start(void) {
  unclipped = [NSHashTable weakObjectsHashTable];
  loadSettings();
  int token;
  notify_register_dispatch("dev.mtweak.tumble/changed", &token, dispatch_get_main_queue(), ^(int t) {
    loadSettings();
    arrangeAll(YES);
  });
  // For a shell, and for tests: notifyutil -p dev.mtweak.tumble/panel
  notify_register_dispatch("dev.mtweak.tumble/shake", &token, dispatch_get_main_queue(), ^(int t) { jolt(); });
  notify_register_dispatch("dev.mtweak.tumble/panel", &token, dispatch_get_main_queue(), ^(int t) { togglePanel(homeWindow()); });
  // Nothing of UIKit or CoreMotion here: SpringBoard has not started yet, and a constructor
  // that waits for either can stop it from starting at all.
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
    motion = [CMMotionManager new];
    if (motion.deviceMotionAvailable) {
      motion.deviceMotionUpdateInterval = 1.0 / 20;
      [motion startDeviceMotionUpdatesToQueue:NSOperationQueue.mainQueue withHandler:^(CMDeviceMotion *sample, NSError *error) {
        if (!sample) return;
        // A shake: more than a g on top of gravity, and not again while the last one settles.
        CMAcceleration push = sample.userAcceleration;
        if (push.x * push.x + push.y * push.y + push.z * push.z > 1.3 * 1.3 && CFAbsoluteTimeGetCurrent() - lastJolt > 1.2) jolt();
        // Smoothed a little; the icons move again only when the tilt has changed enough to see.
        gravity.x += (sample.gravity.x - gravity.x) * 0.35;
        gravity.y += (sample.gravity.y - gravity.y) * 0.35;
        CGFloat tilt = gravity.x + gravity.y * 2;
        if (fabs(tilt - lastTilt) < 0.012) return;
        lastTilt = tilt;
        arrangeAll(YES);
      }];
    }
    // Windows come and go (a Duo's inner ones appear when it first opens), and a page
    // scrolled to while tilted brings icons that were not arranged.
    settle = [NSTimer scheduledTimerWithTimeInterval:0.7 repeats:YES block:^(NSTimer *timer) {
      watchWindows();
      if (active()) arrangeAll(YES);
    }];
  });
}
