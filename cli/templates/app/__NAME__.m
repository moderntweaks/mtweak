// __NAME__: a tweak for __BUNDLE__. One file, Xcode's iOS SDK alone, no Theos.
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>

// ---- helpers ---------------------------------------------------------------------------------

// Replaces -[className selector] with `mine` and gives the original to call, or NULL (and a
// line in the log) where the class has no such method. A method the class only inherits gets
// its own copy first, so that the superclass and its other subclasses stay as they are.
static IMP hook(NSString *className, SEL selector, IMP mine) {
  Class c = NSClassFromString(className);
  Method method = class_getInstanceMethod(c, selector);
  if (!method) {
    NSLog(@"__NAME__: no -[%@ %@] here", className, NSStringFromSelector(selector));
    return NULL;
  }
  IMP original = method_getImplementation(method);
  if (class_addMethod(c, selector, mine, method_getTypeEncoding(method))) return original;
  return method_setImplementation(method, mine);
}

// The same for a class method, +[className selector].
static IMP hookClass(NSString *className, SEL selector, IMP mine) {
  Class meta = object_getClass(NSClassFromString(className));
  Method method = meta ? class_getInstanceMethod(meta, selector) : NULL;
  if (!method) {
    NSLog(@"__NAME__: no +[%@ %@] here", className, NSStringFromSelector(selector));
    return NULL;
  }
  IMP original = method_getImplementation(method);
  if (class_addMethod(meta, selector, mine, method_getTypeEncoding(method))) return original;
  return method_setImplementation(method, mine);
}

// Every view under `root` (it too) that is of the class named, which need not be linked.
static NSArray<UIView *> *viewsOfClass(UIView *root, NSString *className) {
  NSMutableArray *found = [NSMutableArray array];
  Class c = NSClassFromString(className);
  if (!c || !root) return found;
  NSMutableArray *queue = [NSMutableArray arrayWithObject:root];
  while (queue.count) {
    UIView *view = queue.firstObject;
    [queue removeObjectAtIndex:0];
    if ([view isKindOfClass:c]) [found addObject:view];
    [queue addObjectsFromArray:view.subviews];
  }
  return found;
}

// The views UIKit hangs beside a view by their layers only: the glass or material behind a
// bar, a plate or a Dock. They are in no `subviews`; `mtweak inspect` marks them "by its layer only".
static NSArray<UIView *> *layerViews(UIView *view) {
  NSMutableArray *found = [NSMutableArray array];
  CALayer *top = view.layer;
  while (top.superlayer && top.superlayer.delegate == (id)view) top = top.superlayer;
  NSMutableArray<CALayer *> *todo = [NSMutableArray arrayWithObject:top];
  while (todo.count) {
    CALayer *layer = todo.firstObject;
    [todo removeObjectAtIndex:0];
    for (CALayer *sub in layer.sublayers) {
      id owner = sub.delegate;
      if (owner == view) [todo addObject:sub];
      else if ([owner isKindOfClass:UIView.class] && ![view.subviews containsObject:owner]) [found addObject:owner];
    }
  }
  return found;
}

// The view controller on top of the app right now: where to present an alert from, when the
// object you hooked is not a view controller itself.
static UIViewController *topController(void) {
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState != UISceneActivationStateForegroundActive) continue;
    for (UIWindow *window in ((UIWindowScene *)scene).windows) {
      if (!window.isKeyWindow) continue;
      UIViewController *top = window.rootViewController;
      while (top.presentedViewController) top = top.presentedViewController;
      return top;
    }
  }
  return nil;
}

// ---- the tweak -------------------------------------------------------------------------------

// A hook is three things: where the original is kept, your function (self and _cmd first, then
// the method's own arguments, the same result), and the line in start() that puts it in.
//
//   static void (*original_viewDidAppear)(UIViewController *, SEL, BOOL);
//   static void my_viewDidAppear(UIViewController *self, SEL _cmd, BOOL animated) {
//     original_viewDidAppear(self, _cmd, animated);
//     NSLog(@"__NAME__: %@ appeared", self.class);
//   }
//   ... in start():
//   original_viewDidAppear = (void *)hook(@"SomeViewController", @selector(viewDidAppear:), (IMP)my_viewDidAppear);

__attribute__((constructor)) static void start(void) {
  NSLog(@"__NAME__: loaded into %@", NSBundle.mainBundle.bundleIdentifier);
}
