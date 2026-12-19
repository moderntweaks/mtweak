<!-- SPDX-License-Identifier: MIT -->
# Techniques

Each is a piece to put into the project `mtweak new --template app` made, which has the
helpers `hook(className, selector, mine)`, `hookClass`, `viewsOfClass(root, className)`,
`layerViews(view)` and `topController()`.
Names like `XYBannerView` stand for what `mtweak inspect` and `mtweak classes` showed you.

A hook is always the same three parts:

```objc
static void (*original_layoutSubviews)(UIView *, SEL);            // 1. where the original is kept
static void my_layoutSubviews(UIView *self, SEL _cmd) {           // 2. yours: self, _cmd, then the arguments
  original_layoutSubviews(self, _cmd);
  // the change
}
// 3. in start():
original_layoutSubviews = (void *)hook(@"XYBannerView", @selector(layoutSubviews), (IMP)my_layoutSubviews);
```

Take the argument and result types from `mtweak classes`: it prints
`- (void)setTitle:(NSString *)a1 forState:(unsigned long long)a2`, so yours is
`static void my_setTitle(id self, SEL _cmd, NSString *title, unsigned long long state)`.
A wrong type here is the usual cause of a crash.

## Classes without headers

The SDK has no headers for an app's classes or for private ones. Three ways, in this order:

```objc
// 1. Key-value coding, for a property or an ivar:
UILabel *label = [self valueForKey:@"titleLabel"];
[self setValue:@YES forKey:@"compact"];

// 2. Declare what you call. The compiler only needs the shape:
@interface XYBannerView : UIView
@property (nonatomic, copy) NSString *message;
- (void)dismissAnimated:(BOOL)animated;
@end
// then cast: [(XYBannerView *)view dismissAnimated:YES];   and NSClassFromString(@"XYBannerView") for the class

// 3. A message by hand, for a one-off:
((void (*)(id, SEL, BOOL))objc_msgSend)(view, NSSelectorFromString(@"dismissAnimated:"), YES);
```

Test first where it may be missing: `[view respondsToSelector:NSSelectorFromString(@"...")]`.
`valueForKey:` throws for a key that is not there; wrap it in `@try` when unsure.

## Hide something

Hide it where it lays itself out, so that it stays hidden when the app shows it again:

```objc
static void (*original_layout)(UIView *, SEL);
static void my_layout(UIView *self, SEL _cmd) {
  original_layout(self, _cmd);
  self.hidden = YES;
}
// start(): original_layout = (void *)hook(@"XYBannerView", @selector(layoutSubviews), (IMP)my_layout);
```

- If the app sets `hidden` itself afterwards, hook `setHidden:` of that class and pass `YES`.
- Hidden leaves a gap. To close it, give the view no size: hook `intrinsicContentSize` (return
  `CGSizeZero`) or `sizeThatFits:`; in a list, make the row's height 0
  (`tableView:heightForRowAtIndexPath:` on the list's delegate, see "Rows of a list") or leave
  the row out where the data comes from.
- To hide something inside the view you hooked (the label of a tab button, of a cell), find
  it with `viewsOfClass(self, @"UILabel")`, not `self.subviews`: in `mtweak inspect` a line
  that starts with `…2` is two levels below the line above it. A bar may hold the same
  button twice (iOS 27's tab bar has a copy for the selected state): change every match.
- In a grid or stack the app lays out itself (tiles, a custom container), the others keep
  their places and a hole stays. After the original layout, set the frames of the others
  yourself, in the order they had, and try that each still takes its tap at its new place.
- In a layout hook, set `hidden` or `frame` only when the value differs, and never set a
  thing and set it back in the same pass: each change asks for another layout, and the app
  hangs in a loop.
- The class is a plain `UIView` or `UILabel`? Then hook the owner: the controller's
  `viewDidLayoutSubviews`, and find the view from there
  (`viewsOfClass(self.view, @"...")`, or by its text or accessibility identifier).

## Change a text

Best is where the text comes from: a method of the app's own class that returns the string.
Look for it in the class that owns the label and in its controller: `mtweak classes Owner`
lists properties and methods of type `NSString *` (a `summary`, a `title`, a `...Text`).

```objc
static NSString *(*original_title)(id, SEL);
static NSString *my_title(id self, SEL _cmd) {
  NSString *was = original_title(self, _cmd);
  return [was isEqualToString:@"No Notes"] ? @"Nothing yet" : was;
}
```

Where there is none, change it as it is set, for that owner only:

```objc
static void (*original_setText)(UILabel *, SEL, NSString *);
static void my_setText(UILabel *self, SEL _cmd, NSString *text) {
  // Only labels inside the app's own view: every other label in the app stays as it is.
  UIView *up = self;
  while (up && ![up isKindOfClass:NSClassFromString(@"XYSummaryView")]) up = up.superview;
  original_setText(self, _cmd, up && [text isEqualToString:@"No Notes"] ? @"Nothing yet" : text);
}
// start(): original_setText = (void *)hook(@"UILabel", @selector(setText:), (IMP)my_setText);
```

The text VoiceOver reads (`label "..."` in `mtweak inspect`) is kept apart from the text
shown: set `accessibilityLabel` too if the two should agree.

A label may be given an attributed string instead (`setAttributedText:`): hook that one if
`setText:` is never called for it. A label that is not in the window yet has no superview:
then decide in the owner's `layoutSubviews` or `didMoveToWindow`.

## Change a color, a font, a shape

In the owner's `layoutSubviews` (views) or `viewDidLayoutSubviews` (controllers), after the
original:

```objc
self.backgroundColor = UIColor.systemIndigoColor;
self.layer.cornerRadius = 12;
self.layer.masksToBounds = YES;
self.tintColor = UIColor.systemOrangeColor;
label.font = [UIFont systemFontOfSize:label.font.pointSize weight:UIFontWeightBold];
```

Two views of one class on the page (a big clock and a small one)? Tell them apart by what
`mtweak inspect` prints for each: `id ...` is `view.accessibilityIdentifier`, the owner is
`controller ...`, or compare sizes. Change only the one meant.

`tintColor` colors bar buttons and symbols. A color that comes back at once is set by the app
in the same pass: hook the setter (`setBackgroundColor:`) of that class instead.

## Change what a tap does

`mtweak inspect` prints the action: `action -[XYCartController buyTapped:]`, or a gesture's:
`gesture UITapGestureRecognizer -[XYCard handleTap:]`. Hook that method:

```objc
static void (*original_buyTapped)(UIViewController *, SEL, id);
static void my_buyTapped(UIViewController *self, SEL _cmd, id sender) {
  UIAlertController *ask = [UIAlertController alertControllerWithTitle:@"Buy?" message:nil preferredStyle:UIAlertControllerStyleAlert];
  [ask addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
  [ask addAction:[UIAlertAction actionWithTitle:@"Buy" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
    original_buyTapped(self, _cmd, sender);
  }]];
  [self presentViewController:ask animated:YES completion:nil];
}
```

- The owner of the action is not always a view controller (`mtweak classes` shows its
  superclasses): then present from `topController()` instead of `self`.
- One action often serves two states (Start and Stop are one button): look at `sender`
  (`[(UIButton *)sender currentTitle]`) or at the owner's state, and ask only for the one meant.
- Try both answers: Cancel must leave things as they were, the other must do the original.
  With the alert up, a button's name may be on screen twice (the alert's and the app's):
  tap by position (`carryseed tap x= y=` from `carryseed screen`), not by text.
- To do nothing on a tap: do not call the original.
- To need a long press instead: do nothing in the tap's method, and add a
  `UILongPressGestureRecognizer` to the view (next section) whose action calls the original.
- No action printed? The view is a cell (the list's delegate gets
  `tableView:didSelectRowAtIndexPath:` or `collectionView:didSelectItemAtIndexPath:`), or a
  button with a `UIAction` (hook `sendAction:` on that control's class, or
  `sendActionsForControlEvents:`), or SwiftUI (see pitfalls.md).

## Add a gesture or a button

A tweak has no class of its own that UIKit can call, so give the app's class a new method:

```objc
static void my_longPressed(UIView *self, SEL _cmd, UILongPressGestureRecognizer *press) {
  if (press.state != UIGestureRecognizerStateBegan) return;
  NSLog(@"Name: long press on %@", self.class);
}

static void (*original_didMoveToWindow)(UIView *, SEL);
static void my_didMoveToWindow(UIView *self, SEL _cmd) {
  original_didMoveToWindow(self, _cmd);
  if (!self.window || objc_getAssociatedObject(self, "NameAdded")) return;   // once a view
  objc_setAssociatedObject(self, "NameAdded", @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  [self addGestureRecognizer:[[UILongPressGestureRecognizer alloc] initWithTarget:self action:NSSelectorFromString(@"name_longPressed:")]];
  self.userInteractionEnabled = YES;
}
// start():
class_addMethod(NSClassFromString(@"XYCard"), NSSelectorFromString(@"name_longPressed:"), (IMP)my_longPressed, "v@:@");
original_didMoveToWindow = (void *)hook(@"XYCard", @selector(didMoveToWindow), (IMP)my_didMoveToWindow);
```

A button is the same with `[UIButton buttonWithType:UIButtonTypeSystem]`,
`addTarget:self action:... forControlEvents:UIControlEventTouchUpInside`, added in the
controller's `viewDidLoad` hook to `self.view`, placed in `viewDidLayoutSubviews`. For a bar
button: `self.navigationItem.rightBarButtonItems`, with the controller as target. Prefix the
methods you add (`name_...`) so they cannot meet one of the app's.

## A button in a navigation bar or toolbar

Bar buttons are not views of the app's: on screen they are UIKit's `_UIButtonBarButton`,
all alike (`mtweak inspect` tells them apart by `image symbol(system: magnifyingglass)` and
by position). What the app owns is the `UIBarButtonItem`. Find where it comes from:
`mtweak classes TheController --method BarButtonItem` (also try `--method Button`,
`--method navigationItem`), then change the item where the app asks for it:

```objc
static UIBarButtonItem *(*original_searchItem)(id, SEL);
static UIBarButtonItem *my_searchItem(id self, SEL _cmd) {
  UIBarButtonItem *item = original_searchItem(self, _cmd);
  if (@available(iOS 16.0, *)) item.hidden = YES;   // the bar closes the gap itself
  return item;
}
```

No getter of the app's? Hook the controller's `viewWillAppear:` and filter
`self.navigationItem.rightBarButtonItems` (and `leftBarButtonItems`, `self.toolbarItems`),
telling items apart by `item.image`, `item.title`, `item.action` or
`item.accessibilityIdentifier`. Something newer than the project's minimum iOS (15.0 in
`mtweak.json`) needs `if (@available(iOS N, *))` around it, or the compiler warns.

## Rows of a list

Lists ask their data source and delegate, usually the view controller `mtweak inspect` names
as `controller`. Find who has the methods:
`mtweak classes XYListController --method tableView` (or `collectionView`).

```objc
// Change each row as it is made:
static UITableViewCell *(*original_cell)(id, SEL, UITableView *, NSIndexPath *);
static UITableViewCell *my_cell(id self, SEL _cmd, UITableView *table, NSIndexPath *path) {
  UITableViewCell *cell = original_cell(self, _cmd, table, path);
  cell.backgroundColor = path.row % 2 ? UIColor.secondarySystemBackgroundColor : UIColor.systemBackgroundColor;
  return cell;
}
// start(): hook(@"XYListController", @selector(tableView:cellForRowAtIndexPath:), (IMP)my_cell)
```

- Cells are reused: set the change for every row (both branches), not only where it applies.
- A collection view with a diffable data source or cell registrations has no
  `cellForItemAt` of the app's: hook the cell class instead (`layoutSubviews`,
  `prepareForReuse`, or its `setXxx:`/`configure...` method from `mtweak classes`).
- Fewer rows: hook `tableView:numberOfRowsInSection:` together with the cell method, or
  better the model method that returns the array.

## A row of a SwiftUI list

A SwiftUI `List` is a collection view (`SwiftUI.UpdateCoalescingCollectionView`) whose cells
are `SwiftUI.ListCollectionViewCell`; there is no data source of the app's to hook. The cell
has only what `UICollectionViewCell` gives it, and that is enough to hide or restyle a row
by its place in the list:

```objc
static UICollectionViewLayoutAttributes *(*original_fit)(UICollectionViewCell *, SEL, UICollectionViewLayoutAttributes *);
static UICollectionViewLayoutAttributes *my_fit(UICollectionViewCell *self, SEL _cmd, UICollectionViewLayoutAttributes *attributes) {
  UICollectionViewLayoutAttributes *out = original_fit(self, _cmd, attributes);
  BOOL mine = attributes.indexPath.section == 0 && attributes.indexPath.item == 0;
  if (mine) {
    out = [out copy];
    CGRect frame = out.frame;
    frame.size.height = 0;          // no height, so the rows below move up
    out.frame = frame;
  }
  self.hidden = mine;               // both ways: cells are reused
  return out;
}
// start(): original_fit = (void *)hook(@"SwiftUI.ListCollectionViewCell", @selector(preferredLayoutAttributesFittingAttributes:), (IMP)my_fit);
```

- The same works for other cells that have no data source of the app's to hook, such as
  tips (`TipKit.TipUICollectionViewCell`): `mtweak inspect --at X,Y` names the cell class.
- This cell class is every SwiftUI list of the app: say which list you mean. Walk up from
  the cell to its collection view and compare its frame or its place among the windows
  (a sidebar is the narrow one at the left), or check which controller is in front.
- A row that was a section of its own leaves that section's spacing behind: a band of empty
  space. Look at a picture. To close it, also give the section's header and footer
  (`UICollectionReusableView` subclasses, `mtweak inspect --all`) no height the same way.
- The cell's `accessibilityLabel` is nil unless VoiceOver runs: the index path is the key.
  Rows move when the app adds one; log the index path you matched.

## A plate, glass or blur behind something

The frosted plate behind a Dock, a bar or a card is often no subview and no background
color. `mtweak inspect --at X,Y --all` shows what it is:

- A view marked `by its layer only` (`UIKit._GlassGroupView` and the like) under the view
  it belongs to: UIKit hung it beside that view's layer. It is in no `subviews`;
  `layerViews(owner)` finds it. Hide it after the owner's layout:

  ```objc
  static void (*original_layout)(UIView *, SEL);
  static void my_layout(UIView *self, SEL _cmd) {
    original_layout(self, _cmd);
    for (UIView *glass in layerViews(self)) if (!glass.hidden) glass.hidden = YES;
  }
  // start(): original_layout = (void *)hook(@"SBFloatingDockPlatterView", @selector(layoutSubviews), (IMP)my_layout);
  ```
- A `UIVisualEffectView`, `_UIBackdropView` or a view of the app's with "Material",
  "Backdrop", "Platter" or "Background" in its class: a normal view, hide it as above
  ("Hide something").
- `layers ...` on a line: a layer of its own kind (a gradient, a shape, a backdrop) draws
  there; hide that layer (`view.layer.sublayers`) or the view.

One class often has several instances, some of them off screen (a Dock for each layout, a
bar for each state). Your hook runs for each; that is fine for a change that suits all.
To change only the one on screen, check `self.window` and its frame.

## Change an answer

Many behaviors are one getter: `isEnabled`, `shouldShowBadge`, `maximumCount`, `columns`.

```objc
static BOOL (*original_showsBadge)(id, SEL);
static BOOL my_showsBadge(id self, SEL _cmd) { return NO; }

static NSInteger (*original_columns)(id, SEL);
static NSInteger my_columns(id self, SEL _cmd) { return original_columns(self, _cmd) + 1; }
```

Find them with `mtweak classes ClassName --method badge` and
`mtweak classes --method numberOfColumns`. Structs (`CGRect`, `CGSize`, `UIEdgeInsets`) are
returned the same way on arm64: `static CGSize my_size(id self, SEL _cmd)`.

## Do something when a page appears

```objc
static void (*original_viewDidAppear)(UIViewController *, SEL, BOOL);
static void my_viewDidAppear(UIViewController *self, SEL _cmd, BOOL animated) {
  original_viewDidAppear(self, _cmd, animated);
  // self.view is on screen now
}
// start(): original_viewDidAppear = (void *)hook(@"XYDetailController", @selector(viewDidAppear:), (IMP)my_viewDidAppear);
```

`hook` works where the class only inherits the method too (it gets its own copy). Do not
hook `UIViewController` itself for one page.

## The Home Screen and Lock Screen

They are SpringBoard: `--bundle com.apple.springboard`, and `mtweak inspect` with the Home
Screen in front. Its views are many windows deep; narrow with `--text` and an icon's name
(the names under icons are pictures, not labels, so no view holds the text: inspect then
shows the views at the place of the text, the icon's own first), or with `--class SBIcon`,
`--class Dock`, `--class Widget`, `--class StatusBar`. Before you hide or change a class
there, see where else it is used: `mtweak inspect --class ThatClass` on the Home Screen, in
a folder and in the Dock. A crash in a
SpringBoard tweak restarts the whole Home Screen, and twice in a row takes the tweak out, so
check lookups with extra care there and keep the constructor short.

An empty spot of the Home Screen: gestures for it go on `SBHomeScreenView`; a touch on
nothing hit-tests to `SBIconScrollView`. `SBRootFolderView` and `SBFolderContainerView` are
above every page (they are not folders the user made): do not take "Folder" in a class
name to mean one.

## Open an app or a link

From inside an app, a link or another app's URL scheme:

```objc
[UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://example.com"] options:@{} completionHandler:nil];
```

From SpringBoard, an app by its bundle identifier (a private class: look it up, test for it):

```objc
@interface FBSSystemService : NSObject
+ (instancetype)sharedService;
- (void)openApplication:(NSString *)bundle options:(NSDictionary *)options withResult:(void (^)(NSError *))result;
@end
// ...
[[NSClassFromString(@"FBSSystemService") sharedService] openApplication:@"com.apple.mobilesafari" options:@{} withResult:nil];
```

Do not call `LSApplicationWorkspace openApplicationWithBundleID:` on the main thread of
SpringBoard: it waits for SpringBoard itself and gives up after ten seconds.

## Try a gesture that has a time limit

`carryseed tap x= y= count=2` is a double tap (Carryseed 0.9.8 and later), `carryseed press
x= y= duration=1` a long press, `carryseed swipe` a swipe. Where the gesture cannot be made
from the command (three fingers, a pinch), say so in your report instead of calling it
done: call the action method once yourself from a test line, log it, and take the line out.
Try also where the gesture must not fire (on an icon, on a button) if your code tells
those apart.

## A setting the user can switch

Read it where it is used, so a change needs no restart:

```objc
static BOOL enabled(void) {
  NSUserDefaults *d = [[NSUserDefaults alloc] initWithSuiteName:@"dev.user.name"];
  return [d objectForKey:@"enabled"] ? [d boolForKey:@"enabled"] : YES;
}
```

A page in Settings for it is a `Preferences.plist` beside the source (PreferenceLoader shows
it; `mtweak package` packs it): https://mtweak.dev/docs/techniques/settings/ . In a sandboxed
app the suite is the app's own; a setting shared with Settings needs the path of the plist
in `/var/mobile/Library/Preferences/` read with `NSDictionary dictionaryWithContentsOfFile:`.
