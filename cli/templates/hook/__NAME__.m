// __NAME__: replaces a method with the Objective-C runtime and calls the original. No Theos.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

// Replaces -[className selector] with `mine`; gives the original, or NULL if there is no such method.
static IMP hook(NSString *className, SEL selector, IMP mine) {
  Method method = class_getInstanceMethod(NSClassFromString(className), selector);
  if (!method) {
    NSLog(@"__NAME__: no -[%@ %@] here", className, NSStringFromSelector(selector));
    return NULL;
  }
  return method_setImplementation(method, mine);
}

// The hook: every Home Screen icon, each time it lays itself out.
static void (*original_layoutSubviews)(UIView *, SEL);
static void my_layoutSubviews(UIView *self, SEL _cmd) {
  original_layoutSubviews(self, _cmd);          // the original first
  static BOOL said;
  if (!said) {
    said = YES;
    NSLog(@"__NAME__: an icon laid out, %@", NSStringFromCGRect(self.frame));
  }
  self.alpha = 0.5;                             // then yours
}

__attribute__((constructor)) static void start(void) {
  NSLog(@"__NAME__: loaded into %@", NSBundle.mainBundle.bundleIdentifier);
  original_layoutSubviews = (void *)hook(@"SBIconView", @selector(layoutSubviews), (IMP)my_layoutSubviews);
}
