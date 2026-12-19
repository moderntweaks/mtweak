// __NAME__: a hook in Logos. %orig calls the original, %ctor is the constructor.
#import <UIKit/UIKit.h>

%hook SBIconView
- (void)layoutSubviews {
  %orig;
  static BOOL said;
  if (!said) {
    said = YES;
    NSLog(@"__NAME__: an icon laid out, %@", NSStringFromCGRect(((UIView *)self).frame));
  }
  ((UIView *)self).alpha = 0.5;
}
%end

%ctor {
  NSLog(@"__NAME__: loaded into %@", NSBundle.mainBundle.bundleIdentifier);
}
