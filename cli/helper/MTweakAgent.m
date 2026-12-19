// SPDX-License-Identifier: MIT
// MTweakAgent: answers `mtweak inspect` and `mtweak classes` from inside an app. It is a tweak
// loaded into every UIKit program of a device you develop on. A request is a file the mtweak
// command puts into the device; the program it names writes its answer beside it. What it
// tells is read from the running program with UIKit and the Objective-C runtime.
#import <objc/message.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <objc/runtime.h>

static NSString *const kFolder = @"/var/tmp/mtweak-agent";
static NSString *lastRequest;

static NSString *text_of(UIView *view) {
  NSString *text = nil;
  if ([view isKindOfClass:UILabel.class]) text = ((UILabel *)view).text;
  else if ([view isKindOfClass:UIButton.class]) text = ((UIButton *)view).currentTitle ?: ((UIButton *)view).configuration.title;
  else if ([view isKindOfClass:UITextField.class]) text = ((UITextField *)view).text.length ? ((UITextField *)view).text : ((UITextField *)view).placeholder;
  else if ([view isKindOfClass:UITextView.class]) text = ((UITextView *)view).text;
  else if ([view isKindOfClass:UISegmentedControl.class]) {
    UISegmentedControl *s = (UISegmentedControl *)view;
    NSMutableArray *titles = [NSMutableArray array];
    for (NSUInteger i = 0; i < s.numberOfSegments; i++) [titles addObject:[s titleForSegmentAtIndex:i] ?: @""];
    text = [titles componentsJoinedByString:@" | "];
  }
  if (text.length > 120) text = [[text substringToIndex:120] stringByAppendingString:@"…"];
  return text;
}

// The first class up the chain that is UIKit's own and public: what the view is, to a reader.
static NSString *kind_of(UIView *view) {
  for (Class c = view.class; c; c = class_getSuperclass(c)) {
    NSString *name = NSStringFromClass(c);
    if ([name hasPrefix:@"UI"] && ![name hasPrefix:@"UIKit"]) return name;
  }
  return @"UIView";
}

static void layerViews(UIView *view, CALayer *layer, int depth, NSMutableArray<UIView *> *found);
static NSDictionary *describe(UIView *view, int depth, int *count) {
  if (*count >= 4000 || depth > 60) return nil;
  if (view.hidden || view.alpha < 0.01) return nil;
  (*count)++;
  NSMutableDictionary *d = [NSMutableDictionary dictionary];
  NSString *name = NSStringFromClass(view.class);
  d[@"class"] = name;
  NSString *kind = kind_of(view);
  if (![kind isEqualToString:name]) d[@"kind"] = kind;
  CGRect r = [view convertRect:view.bounds toCoordinateSpace:view.window.screen.coordinateSpace ?: view.window];
  d[@"frame"] = @[@(round(r.origin.x)), @(round(r.origin.y)), @(round(r.size.width)), @(round(r.size.height))];
  NSString *text = text_of(view);
  if (text.length) d[@"text"] = text;
  if (view.accessibilityLabel.length && ![view.accessibilityLabel isEqualToString:text ?: @""]) {
    NSString *label = view.accessibilityLabel;
    d[@"label"] = label.length > 120 ? [label substringToIndex:120] : label;
  }
  if (view.accessibilityIdentifier.length) d[@"identifier"] = view.accessibilityIdentifier;
  // What is drawn without a view of its own: a layer of a class of its own (a backdrop, a
  // gradient, a shape), filters, and sublayers that belong to no subview (glass and
  // materials are often those).
  NSMutableArray *layers = [NSMutableArray array];
  CALayer *layer = view.layer;
  if (![NSStringFromClass(layer.class) isEqualToString:@"CALayer"]) [layers addObject:NSStringFromClass(layer.class)];
  if (layer.filters.count) [layers addObject:[NSString stringWithFormat:@"filters:%lu", (unsigned long)layer.filters.count]];
  for (CALayer *sub in layer.sublayers) {
    if ([sub.delegate isKindOfClass:UIView.class] || sub.hidden || sub.opacity < 0.01) continue;
    if (layers.count < 8) [layers addObject:[NSString stringWithFormat:@"+%@", NSStringFromClass(sub.class)]];
  }
  if (layers.count) d[@"layers"] = layers;
  if ([view isKindOfClass:UIImageView.class] && ((UIImageView *)view).image) {
    // What picture it is, where UIKit says: a symbol's name ("symbol(system: magnifyingglass)"), an asset's.
    NSString *about = ((UIImageView *)view).image.description;
    NSRange at = [about rangeOfString:@"symbol("];
    if (at.location == NSNotFound) at = [about rangeOfString:@"named("];
    if (at.location != NSNotFound) {
      NSString *rest = [about substringFromIndex:at.location];
      NSRange end = [rest rangeOfString:@")"];
      if (end.location != NSNotFound && end.location < 100) d[@"image"] = [rest substringToIndex:end.location + 1];
    }
  }
  if (view.alpha < 1) d[@"alpha"] = @(round(view.alpha * 100) / 100);
  if (!view.userInteractionEnabled && [view isKindOfClass:UIControl.class]) d[@"disabled"] = @YES;
  UIResponder *next = view.nextResponder;
  if ([next isKindOfClass:UIViewController.class]) d[@"controller"] = NSStringFromClass(next.class);
  if ([view isKindOfClass:UIControl.class]) {
    UIControl *control = (UIControl *)view;
    NSMutableArray *actions = [NSMutableArray array];
    for (id target in control.allTargets) {
      for (NSNumber *event in @[@(UIControlEventTouchUpInside), @(UIControlEventValueChanged), @(UIControlEventPrimaryActionTriggered), @(UIControlEventTouchDown)]) {
        for (NSString *action in [control actionsForTarget:target forControlEvent:event.unsignedIntegerValue]) {
          [actions addObject:[NSString stringWithFormat:@"-[%@ %@]", NSStringFromClass([target class]), action]];
        }
      }
    }
    if (actions.count) d[@"actions"] = actions;
  }
  if (view.gestureRecognizers.count) {
    NSMutableArray *gestures = [NSMutableArray array];
    for (UIGestureRecognizer *g in view.gestureRecognizers) {
      if (!g.enabled) continue;
      NSString *line = NSStringFromClass(g.class);
      // (Its targets and actions are in the description UIKit gives of it.)
      NSString *about = g.description;
      NSRange at = [about rangeOfString:@"action="];
      if (at.location != NSNotFound) {
        NSString *rest = [about substringFromIndex:at.location];
        NSRange end = [rest rangeOfString:@">"];
        line = [line stringByAppendingFormat:@" (%@)", end.location != NSNotFound ? [rest substringToIndex:end.location] : rest];
      }
      [gestures addObject:line.length > 200 ? [line substringToIndex:200] : line];
    }
    if (gestures.count) d[@"gestures"] = gestures;
  }
  if ([view isKindOfClass:UITableViewCell.class] || [view isKindOfClass:UICollectionViewCell.class]) d[@"cell"] = @YES;
  NSMutableArray *children = [NSMutableArray array];
  for (UIView *sub in view.subviews) {
    NSDictionary *child = describe(sub, depth + 1, count);
    if (child) [children addObject:child];
  }
  // Views UIKit hangs in by their layer only (the glass behind a bar or a plate): in the
  // layer tree, of no superview's subviews.
  NSMutableArray<UIView *> *hung = [NSMutableArray array];
  // (A view with glass has a layer around its own, and the glass is a sister of its own.)
  CALayer *top = view.layer;
  while (top.superlayer && top.superlayer.delegate == (id)view) top = top.superlayer;
  layerViews(view, top, 0, hung);
  for (UIView *sub in hung) {
    NSMutableDictionary *child = [describe(sub, depth + 1, count) mutableCopy];
    if (!child) continue;
    child[@"byLayer"] = @YES;
    [children addObject:child];
  }
  if (children.count) d[@"children"] = children;
  return d;
}

static void layerViews(UIView *view, CALayer *layer, int depth, NSMutableArray<UIView *> *found) {
  if (depth > 4) return;
  for (CALayer *sub in layer.sublayers) {
    id owner = sub.delegate;
    if (owner == view) layerViews(view, sub, depth + 1, found);                         // one more layer of the view's own
    else if ([owner isKindOfClass:UIView.class]) {
      if (![view.subviews containsObject:owner] && ![found containsObject:owner] && found.count < 8) [found addObject:owner];
    } else layerViews(view, sub, depth + 1, found);
  }
}

static NSArray<UIWindow *> *windows(void) {
  NSMutableArray *all = [NSMutableArray array];
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:UIWindowScene.class]) continue;
    for (UIWindow *w in ((UIWindowScene *)scene).windows) if (!w.hidden && w.alpha > 0.01) [all addObject:w];
  }
  [all sortUsingComparator:^NSComparisonResult(UIWindow *a, UIWindow *b) { return a.windowLevel < b.windowLevel ? NSOrderedAscending : a.windowLevel > b.windowLevel; }];
  return all;
}

static NSArray *controllers_of(UIViewController *c) {
  if (!c) return @[];
  NSMutableDictionary *d = [NSMutableDictionary dictionaryWithObject:NSStringFromClass(c.class) forKey:@"class"];
  if (c.title.length) d[@"title"] = c.title;
  NSMutableArray *children = [NSMutableArray array];
  for (UIViewController *child in c.childViewControllers) if (child.viewIfLoaded.window) [children addObjectsFromArray:controllers_of(child)];
  if (c.presentedViewController && c.presentedViewController.presentingViewController == c) {
    NSMutableDictionary *p = [controllers_of(c.presentedViewController).firstObject mutableCopy];
    if (p) { p[@"presented"] = @YES; [children addObject:p]; }
  }
  if (children.count) d[@"children"] = children;
  return @[d];
}

static NSDictionary *inspect(void) {
  NSMutableArray *list = [NSMutableArray array];
  int count = 0;
  CGRect screen = UIScreen.mainScreen.bounds;
  for (UIWindow *w in windows()) {
    screen = w.screen.bounds;
    NSMutableDictionary *d = [describe(w, 0, &count) mutableCopy];
    if (!d) continue;
    d[@"level"] = @(w.windowLevel);
    d[@"screen"] = @[@(w.screen.bounds.size.width), @(w.screen.bounds.size.height)];
    if (w.isKeyWindow) d[@"key"] = @YES;
    NSArray *controllers = controllers_of(w.rootViewController);
    if (controllers.count) d[@"controllers"] = controllers;
    [list addObject:d];
  }
  return @{@"screen": @[@(screen.size.width), @(screen.size.height)], @"scale": @(UIScreen.mainScreen.scale), @"views": @(count), @"windows": list};
}

static NSArray *methods_of(Class c) {
  unsigned int n = 0;
  Method *list = class_copyMethodList(c, &n);
  NSMutableArray *out = [NSMutableArray array];
  for (unsigned int i = 0; i < n; i++) {
    NSString *name = NSStringFromSelector(method_getName(list[i]));
    if ([name hasPrefix:@".cxx_"]) continue;
    [out addObject:@{@"name": name, @"types": @(method_getTypeEncoding(list[i]) ?: "")}];
  }
  free(list);
  [out sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) { return [a[@"name"] compare:b[@"name"]]; }];
  return out;
}

static NSDictionary *classes(NSString *query, NSString *method) {
  Class exact = query.length ? NSClassFromString(query) : Nil;
  if (exact && !method.length) {
    NSMutableArray *chain = [NSMutableArray array];
    for (Class c = class_getSuperclass(exact); c; c = class_getSuperclass(c)) [chain addObject:NSStringFromClass(c)];
    unsigned int n = 0;
    Protocol *__unsafe_unretained *protocols = class_copyProtocolList(exact, &n);
    NSMutableArray *adopted = [NSMutableArray array];
    for (unsigned int i = 0; i < n; i++) [adopted addObject:@(protocol_getName(protocols[i]))];
    free(protocols);
    objc_property_t *properties = class_copyPropertyList(exact, &n);
    NSMutableArray *props = [NSMutableArray array];
    for (unsigned int i = 0; i < n; i++) [props addObject:@{@"name": @(property_getName(properties[i])), @"attributes": @(property_getAttributes(properties[i]) ?: "")}];
    free(properties);
    Ivar *ivars = class_copyIvarList(exact, &n);
    NSMutableArray *vars = [NSMutableArray array];
    for (unsigned int i = 0; i < n; i++) [vars addObject:@{@"name": @(ivar_getName(ivars[i]) ?: ""), @"type": @(ivar_getTypeEncoding(ivars[i]) ?: "")}];
    free(ivars);
    Dl_info info = {0};
    NSString *image = dladdr((__bridge void *)exact, &info) && info.dli_fname ? @(info.dli_fname).lastPathComponent : @"";
    return @{@"class": NSStringFromClass(exact), @"superclasses": chain, @"protocols": adopted, @"image": image, @"properties": props, @"ivars": vars,
             @"instanceMethods": methods_of(exact), @"classMethods": methods_of(object_getClass(exact))};
  }
  // A search: classes whose name has the text, or (with a method) classes that implement a
  // method whose name has that text.
  unsigned int n = 0;
  Class *all = objc_copyClassList(&n);
  // The app's own classes first, then those of what it loads: a search for a common word
  // finds hundreds in the frameworks.
  NSMutableArray *found = [NSMutableArray array], *others = [NSMutableArray array];
  NSString *own = NSBundle.mainBundle.bundlePath;
  NSUInteger total = 0;
  for (unsigned int i = 0; i < n; i++) {
    NSString *name = @(class_getName(all[i]));
    if (query.length && [name rangeOfString:query options:NSCaseInsensitiveSearch].location == NSNotFound) continue;
    if (method.length) {
      unsigned int m = 0;
      Method *list = class_copyMethodList(all[i], &m);
      NSMutableArray *hits = [NSMutableArray array];
      for (unsigned int j = 0; j < m; j++) {
        NSString *selector = NSStringFromSelector(method_getName(list[j]));
        if ([selector rangeOfString:method options:NSCaseInsensitiveSearch].location != NSNotFound) [hits addObject:selector];
      }
      free(list);
      if (!hits.count) continue;
      total++;
      const char *image = class_getImageName(all[i]);
      NSMutableArray *into = image && own.length && [@(image) hasPrefix:own] ? found : others;
      if (into.count < 300) [into addObject:@{@"class": name, @"methods": hits.count > 12 ? [hits subarrayWithRange:NSMakeRange(0, 12)] : hits}];
    } else {
      total++;
      const char *image = class_getImageName(all[i]);
      NSMutableArray *into = image && own.length && [@(image) hasPrefix:own] ? found : others;
      if (into.count < 400) [into addObject:name];
    }
  }
  free(all);
  if (!method.length) {
    [found sortUsingSelector:@selector(compare:)];
    [others sortUsingSelector:@selector(compare:)];
  }
  NSUInteger mine = found.count, most = method.length ? 300 : 400;
  for (id other in others) {
    if (found.count >= most) break;
    [found addObject:other];
  }
  return @{@"matches": found, @"total": @(total), @"own": @(mine)};
}

static void answer(NSDictionary *request) {
  NSString *op = request[@"op"];
  NSMutableDictionary *reply = [NSMutableDictionary dictionary];
  @try {
    if ([op isEqualToString:@"inspect"]) [reply addEntriesFromDictionary:inspect()];
    else if ([op isEqualToString:@"ping"]) reply[@"pong"] = @YES;
    else if ([op isEqualToString:@"classes"]) [reply addEntriesFromDictionary:classes(request[@"query"] ?: @"", request[@"method"] ?: @"")];
    else reply[@"error"] = [NSString stringWithFormat:@"no op %@", op];
  } @catch (NSException *e) {
    reply[@"error"] = [NSString stringWithFormat:@"%@: %@", e.name, e.reason];
  }
  reply[@"bundle"] = NSBundle.mainBundle.bundleIdentifier ?: @"";
  reply[@"process"] = NSProcessInfo.processInfo.processName;
  reply[@"agent"] = @1;
  NSData *data = [NSJSONSerialization dataWithJSONObject:reply options:0 error:nil];
  NSString *path = [kFolder stringByAppendingFormat:@"/reply-%@.json", request[@"id"]];
  NSString *part = [path stringByAppendingString:@".part"];
  if ([data writeToFile:part atomically:NO]) rename(part.fileSystemRepresentation, path.fileSystemRepresentation);
  else NSLog(@"MTweakAgent: could not write %@", path);
}

static void look(void) {
  NSData *data = [NSData dataWithContentsOfFile:[kFolder stringByAppendingPathComponent:@"request.json"]];
  if (!data) return;
  NSDictionary *request = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
  if (![request isKindOfClass:NSDictionary.class]) return;
  NSString *identifier = [request[@"id"] description];
  if (!identifier.length || [identifier isEqualToString:lastRequest]) return;
  lastRequest = identifier;
  if (![request[@"bundle"] isEqual:NSBundle.mainBundle.bundleIdentifier]) return;
  answer(request);
}

__attribute__((constructor)) static void start(void) {
  // Apps and SpringBoard, not their extensions or the daemons that happen to link UIKit.
  NSString *path = NSBundle.mainBundle.bundlePath;
  if (![path hasSuffix:@".app"] || !NSBundle.mainBundle.bundleIdentifier) return;
  // The request before this program started is not for it.
  NSData *old = [NSData dataWithContentsOfFile:[kFolder stringByAppendingPathComponent:@"request.json"]];
  NSDictionary *was = old ? [NSJSONSerialization JSONObjectWithData:old options:0 error:nil] : nil;
  if ([was isKindOfClass:NSDictionary.class]) lastRequest = [was[@"id"] description];
  dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
  dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), NSEC_PER_SEC * 3 / 10, NSEC_PER_SEC / 20);
  dispatch_source_set_event_handler(timer, ^{
    // (A stat a tick; the file is read only when it changed.)
    static time_t seen;
    static long seenNanos;
    NSDictionary *a = [NSFileManager.defaultManager attributesOfItemAtPath:[kFolder stringByAppendingPathComponent:@"request.json"] error:nil];
    NSDate *when = a.fileModificationDate;
    if (!when) return;
    NSTimeInterval t = when.timeIntervalSince1970;
    if ((time_t)t == seen && (long)((t - (time_t)t) * 1e9) == seenNanos) return;
    seen = (time_t)t, seenNanos = (long)((t - (time_t)t) * 1e9);
    look();
  });
  dispatch_resume(timer);
  static dispatch_source_t kept;
  kept = timer;
}
