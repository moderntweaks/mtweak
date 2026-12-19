<!-- SPDX-License-Identifier: MIT -->
# When it does not go

## The page is SwiftUI

Signs: `mtweak inspect` shows classes like `_TtGC7SwiftUI...HostingView...` or
`SwiftUI.UpdateCoalescingCollectionView`, few texts, no actions. SwiftUI views are values, not
objects: there is no class per button to hook. What still works:

- **The containers are UIKit.** Lists are collection views with cells
  (`_UICollectionViewListCellContentView`, `SwiftUI...CellHostingView`), navigation bars,
  tab bars, switches (`UISwitch`), text fields and sheets are real views and controllers.
  Hide, resize, recolor or add to those. To pick one row, use its position in the list
  (index path): techniques.md, "A row of a SwiftUI list", is a worked example. Accessibility
  labels are empty unless VoiceOver runs.
- **The model is often Objective-C or a Swift class.** `mtweak classes --method` with a word
  from the feature finds the class that holds the data or the flag; change the answer there
  and SwiftUI draws the result.
- **Swift classes have long names**: use the name exactly as `mtweak classes` prints it, in
  `NSClassFromString(@"Module.ClassName")` or the `_Tt...` form. Only methods marked for
  Objective-C show up; pure Swift methods cannot be hooked this way.
- Say so plainly when the change needs a pure Swift function: that is beyond a runtime hook.

## The change shows, then goes away

The app draws it again. Do the change where the app does: in `layoutSubviews`, in the setter
(`setText:`, `setHidden:`, `setBackgroundColor:`), in the cell's configure method, or in the
method that returns the value. A change made once in `viewDidLoad` or in the constructor
rarely lasts.

## The hook is never called

- Log in the hook's first line and in `start()`; `mtweak install --log` shows both.
- "no -[Class method] here" in the log: the name is wrong. Copy it from `mtweak classes`,
  with every colon.
- The method is called on a subclass that overrides it without calling super: hook the
  subclass (`mtweak inspect` shows the real class of the view on screen).
- The object was made before the tweak could matter (never for an app: the tweak loads
  first). For SpringBoard views that exist already, also apply the change once to the views
  on screen, from `start()` on the main queue:
  `dispatch_async(dispatch_get_main_queue(), ^{ ... });`
- The code runs in another process: a widget, a share sheet and a keyboard are extensions
  with their own bundle identifiers; `carryseed screen` names the app, `mtweak inspect` shows
  hosted views as `_UISceneHostingView` or `_UIRemoteView` with nothing below. Add that
  process's bundle to the filter (`Name.plist`: `Bundles = ( "a", "b" );`).

## A crash at start, or at the first tap

- Argument or result types of the hook differ from the method's (see `mtweak classes`).
- The original was NULL and was called: `if (!original_x) return;` or do not install the
  hook's body at all.
- UIKit was used in the constructor before the app was up: in `start()` only install
  hooks; touch views later, from a hook or from `dispatch_async(dispatch_get_main_queue(), …)`.
- UIKit off the main thread: wrap in `dispatch_async(dispatch_get_main_queue(), ^{ ... });`.
- `valueForKey:` with a key that is not there.
- The reason is in the log: `carryseed log bundle=B previous=true lines=40` (for SpringBoard
  without `bundle`). An uncaught exception names itself and the selector; a bad access names
  nothing: look at the last hook that logged.

## A gesture you added never fires

- Log the touches before guessing again: hook `-[UIApplication sendEvent:]`, and for each
  touch of the event log `touch.phase` (0 began, 3 ended, 4 cancelled), `touch.tapCount`,
  `touch.view.class` and the place. Call the original. Take the hook out when you know.
- A button that opens a menu opens it at the first touch: the touch is cancelled, the menu
  is in front, and a second tap lands on the menu. A double tap cannot be put on such a
  button. Tell the user, and offer what can be done: a long press somewhere else, a double
  tap on the title or on an empty part of the bar, or a new button.
- Buttons of the glass bars are often not `UIBarButtonItem`s of the app's (`mtweak inspect`
  shows an image view with `image symbol(...)` inside a SwiftUI or glass view, with no
  action and no getter in the controller). The image view does not take touches; the view
  that does is above it. Put your own view or button beside it instead of changing it.
- A recognizer on a view with `userInteractionEnabled` off, or under another view that
  takes the touch, is never asked.

## The page is blank, or nothing moves

The app hangs: `mtweak install` says `hung`, `mtweak inspect` says the app did not answer.
A hook does not return, nearly always a layout hook whose change asks for a layout again
(setting `hidden`, `frame`, a constraint or a text to a new value on every pass). Make the
change only when the value differs, or make it in a setter instead. Take the tweak out
(`carryseed tweak remove name=Name`) if you cannot see the cause at once.

## The app comes back at its first page

Installing ends the app and opens it again. Go back to the page with `carryseed tap`, the way
the user got there, before you judge the change. A page that needs data the user typed may be
quicker for them to reopen: ask.

## It must also run on RootHide, or on a real device

- `mtweak package` makes both packages from the one library. Do not write `/var/jb/` into the
  code: on RootHide that folder has another name
  (https://mtweak.dev/docs/background/rootless-roothide/).
- A real jailbroken device runs the same package. What differs from Carryseed: the iOS
  version (class names move between versions: test for the class, log when it is missing),
  and hardware the Mac does not have. Say which iOS version you made it on
  (`carryseed devices`).
- Carryseed has no cellular radio, no Face ID sensor and no Apple Account: tweaks for those
  parts cannot be seen working there.

## Things that look like bugs and are not

- `mtweak install` into SpringBoard twice within a minute after a crash: iOS restarts
  itself after about three SpringBoard crashes a minute, and the device stops. Wait a minute.
- "did not answer" from `mtweak inspect` right after `mtweak install`: the app is still
  starting. Wait two seconds.
- Texts in `carryseed screen` that no view has: they are read off the picture, not from
  the views (and may be a little off: "lC" for an icon).
