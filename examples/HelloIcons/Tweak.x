// SPDX-License-Identifier: MIT
// HelloIcons: a first Logos tweak. Every Home Screen icon is drawn half see-through.
#import <UIKit/UIKit.h>

%hook SBIconView
- (void)layoutSubviews {
  %orig;
  static BOOL said;
  if (!said) {
    said = YES;
    NSLog(@"HelloIcons: an icon laid out, %@", NSStringFromCGRect(((UIView *)self).frame));
  }
  ((UIView *)self).alpha = 0.5;
}
%end

%ctor {
  NSLog(@"HelloIcons: loaded into %@", NSBundle.mainBundle.bundleIdentifier);
}
