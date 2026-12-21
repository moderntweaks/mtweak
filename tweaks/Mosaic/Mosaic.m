// SPDX-License-Identifier: MIT
// Mosaic: a small icon theme engine. It reads the icon themes SnowBoard, NeonBoard and Anemone
// read (Library/Themes/NAME.theme/IconBundles/BUNDLE-large.png) and puts their icons on the
// Home Screen, the Dock, folders and the App Library. Icons only: no masks, fonts, sounds or
// effects. For those, use a full engine.
//
// It runs in SpringBoard alone. On iOS 26 and later SpringBoard draws an app's icon as a layer
// from Icon Services; for an app a theme has an icon for, SBLeafIcon is told it has no Icon
// Services icon and no layers, so SpringBoard asks it for an image, and the image is the
// theme's, masked by SpringBoard itself (+[SBIcon iconImageFromUnmaskedImage:info:]). Apps
// the themes leave out are not touched.
//
// Which themes: the preferences domain dev.mtweak.mosaic, key Themes, an array of theme names
// (with or without ".theme"), the first winning; without it, every theme installed, in the
// order of their names. Read when SpringBoard starts.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>

typedef struct {
  CGSize size;
  double scale;
  double continuousCornerRadius;
} SBIconImageInfo;

static NSArray<NSString *> *themeDirs;  // each enabled theme's IconBundles folder
static NSCache<NSString *, UIImage *> *images;
static NSMutableSet<NSString *> *missing;

// Rootless (/var/jb), RootHide (its random root, where /var/jb is a link the package manager
// keeps) and rootful devices.
static NSString *themesRoot(void) {
  for (NSString *dir in @[ @"/var/jb/Library/Themes", @"/Library/Themes" ]) {
    BOOL isDir = NO;
    if ([NSFileManager.defaultManager fileExistsAtPath:dir isDirectory:&isDir] && isDir) return dir;
  }
  return @"/var/jb/Library/Themes";
}

static void loadSettings(void) {
  CFPreferencesAppSynchronize(CFSTR("dev.mtweak.mosaic"));
  NSArray *names = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("Themes"), CFSTR("dev.mtweak.mosaic")));
  NSMutableArray *dirs = [NSMutableArray array];
  NSString *root = themesRoot();
  if (![names isKindOfClass:NSArray.class])
    names = [[NSFileManager.defaultManager contentsOfDirectoryAtPath:root error:nil]
        sortedArrayUsingSelector:@selector(localizedStandardCompare:)];
  if ([names isKindOfClass:NSArray.class])
    for (NSString *name in names) {
      if (![name isKindOfClass:NSString.class] || name.length == 0 || [name containsString:@"/"]) continue;
      NSString *folder = [name hasSuffix:@".theme"] ? name : [name stringByAppendingString:@".theme"];
      NSString *dir = [[root stringByAppendingPathComponent:folder] stringByAppendingPathComponent:@"IconBundles"];
      if ([NSFileManager.defaultManager fileExistsAtPath:dir]) [dirs addObject:dir];
    }
  themeDirs = dirs;
  [images removeAllObjects];
  [missing removeAllObjects];
}

// The theme's picture of an app's icon, the first enabled theme's that has one. Themes name
// them several ways; the largest of a name wins, as SpringBoard scales it down.
static UIImage *themedImage(NSString *bundle) {
  if (bundle.length == 0 || themeDirs.count == 0) return nil;
  UIImage *image = [images objectForKey:bundle];
  if (image) return image;
  if ([missing containsObject:bundle]) return nil;
  NSArray *names = @[ @"-large@3x.png", @"-large@2x.png", @"-large.png", @"@3x.png", @"@2x.png", @".png" ];
  for (NSString *dir in themeDirs)
    for (NSString *suffix in names) {
      NSString *path = [dir stringByAppendingPathComponent:[bundle stringByAppendingString:suffix]];
      image = [UIImage imageWithContentsOfFile:path];
      if (image) {
        [images setObject:image forKey:bundle];
        return image;
      }
    }
  [missing addObject:bundle];
  return nil;
}

static NSString *bundleOf(id icon) {
  if (![icon respondsToSelector:@selector(applicationBundleID)]) return nil;
  NSString *bundle = ((NSString * (*)(id, SEL)) objc_msgSend)(icon, @selector(applicationBundleID));
  return [bundle isKindOfClass:NSString.class] ? bundle : nil;
}

static BOOL themed(id icon) { return themedImage(bundleOf(icon)) != nil; }

static UIImage *maskedImage(id icon, SBIconImageInfo info) {
  UIImage *image = themedImage(bundleOf(icon));
  if (!image) return nil;
  Class sbIcon = objc_getClass("SBIcon");
  SEL mask = @selector(iconImageFromUnmaskedImage:info:);
  if ([sbIcon respondsToSelector:mask])
    return ((UIImage * (*)(id, SEL, UIImage *, SBIconImageInfo)) objc_msgSend)(sbIcon, mask, image, info);
  return image;
}

// Each hook keeps the method it replaces and calls it for icons no theme has.
static void hookBool(Class cls, SEL sel) {
  Method m = class_getInstanceMethod(cls, sel);
  if (!m) return;
  BOOL (*orig)(id, SEL) = (BOOL(*)(id, SEL))method_getImplementation(m);
  method_setImplementation(m, imp_implementationWithBlock(^BOOL(id self) {
                             return themed(self) ? NO : orig(self, sel);
                           }));
}

static void install(void) {
  Class leaf = objc_getClass("SBLeafIcon");
  if (!leaf) return;
  // Not an Icon Services icon, and no layer of its own: SpringBoard then asks for an image.
  hookBool(leaf, @selector(isIconImageHandledInternallyWithIconServices));
  hookBool(leaf, @selector(supportsIconLayers));
  hookBool(leaf, @selector(supportsCachedIconLookup));

  SEL make = @selector(makeIconImageWithInfo:traitCollection:context:options:);
  Method m = class_getInstanceMethod(leaf, make);
  if (m) {
    id (*orig)(id, SEL, SBIconImageInfo, id, id, unsigned long long) =
        (id(*)(id, SEL, SBIconImageInfo, id, id, unsigned long long))method_getImplementation(m);
    method_setImplementation(m, imp_implementationWithBlock(^id(id self, SBIconImageInfo info, id traits, id context, unsigned long long options) {
                               UIImage *image = maskedImage(self, info);
                               return image ?: orig(self, make, info, traits, context, options);
                             }));
  }
  // Where SpringBoard still asks for a layer, one made from the themed image.
  for (NSString *name in @[ @"makeIconLayerWithInfo:traitCollection:context:options:",
                            @"makeIconLayerNativelyOrFromImageIfNecessaryWithInfo:traitCollection:context:options:" ]) {
    SEL sel = NSSelectorFromString(name);
    Method lm = class_getInstanceMethod(leaf, sel);
    if (!lm) continue;
    id (*orig)(id, SEL, SBIconImageInfo, id, id, unsigned long long) =
        (id(*)(id, SEL, SBIconImageInfo, id, id, unsigned long long))method_getImplementation(lm);
    method_setImplementation(lm, imp_implementationWithBlock(^id(id self, SBIconImageInfo info, id traits, id context, unsigned long long options) {
                               UIImage *image = maskedImage(self, info);
                               Class sbIcon = objc_getClass("SBIcon");
                               if (image && [sbIcon respondsToSelector:@selector(makeIconLayerFromImage:)])
                                 return ((id(*)(id, SEL, UIImage *))objc_msgSend)(sbIcon, @selector(makeIconLayerFromImage:), image);
                               return orig(self, sel, info, traits, context, options);
                             }));
  }
}

__attribute__((constructor)) static void init(void) {
  if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
  images = [NSCache new];
  missing = [NSMutableSet set];
  loadSettings();
  if (themeDirs.count) install();
}
