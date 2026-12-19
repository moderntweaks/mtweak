---
# SPDX-License-Identifier: MIT
name: mtweak
description: Make an iOS tweak from the user's description, for the page the user has open in Carryseed (iOS running on their Mac). Use when the user asks to change how an iOS app or the Home Screen looks or behaves ("hide this banner", "make this button do X", "change this text", "add a gesture here"), asks for a tweak, a hook or a jailbreak tweak to be written, or asks what class draws something on an iOS screen. Looks into the running app with the `mtweak` command (which views are on screen, which classes and methods are behind them), writes the tweak, installs it in seconds, checks the result on the screen, and packs it as a .deb for rootless and RootHide.
license: MIT
---

# Making a tweak for the page in front

The user has an iPhone or iPad running in Carryseed on this Mac, with an app open on the page
they want changed, and tells you the change in their own words. You find what draws that page,
write a small library that changes it (a tweak), put it into the device, and look at the
result. One round takes about ten seconds, so work in small rounds: one change, install, look.

Two commands do the work. `mtweak` makes, builds, installs and looks into apps. `carryseed`
shows the screen and touches it. If `mtweak` is not installed, use `npx mtweak` in its place.

## Before the first round

```sh
mtweak doctor      # Xcode's iOS SDK, the carryseed command, a device with packages
mtweak setup       # once a device: ElleKit and the helper that answers inspect and classes
```

- `mtweak doctor` says what is missing and how to get it. Tell the user; do not work around it.
- `mtweak setup` restarts SpringBoard. An app takes the helper when it next starts: if
  `mtweak inspect` says the app did not answer, the app was open before. Then say so to the
  user and reopen it (`carryseed kill bundle=B`, `carryseed open bundle=B`), and go back to
  the page by tapping (`carryseed screen`, `carryseed tap text=...`), or ask the user to.
- Do not start, stop or reset the user's device unless they ask.

## The round

1. **See what the user sees.** `carryseed screen image=false` gives the app in front
   (`"app"`: a bundle identifier, empty for the Home Screen, which is SpringBoard,
   `com.apple.springboard`; the Lock Screen is SpringBoard too, and only its texts, a date and
   a time, tell it from the Home Screen) and the texts on screen with their positions. Use
   `carryseed screen out=FILE` and read the picture when the texts are not enough.
2. **Find the view.** `mtweak inspect` prints the views of the app in front: class, position
   (the same positions `carryseed` uses), text, the view controller that owns it, and the
   actions and gestures the app put on it. Narrow it:
   - `mtweak inspect --text "Buy now"`: the views with that text, each with the path from the
     window down to it. Where no view holds the text (SwiftUI), it shows the views at the
     place `carryseed` sees the text.
   - `mtweak inspect --at 640,380`: the views at a position.
   - `mtweak inspect --class Banner`: views or controllers whose class has that in its name.
   - `--all` adds the views that say nothing (plain containers, UIKit's own recognizers).
   - At a position several views match, the smallest first: the first match is usually the
     one meant, the later ones what lies behind it.
3. **Find the method.** `mtweak classes ClassName` prints what the class itself has:
   superclasses, properties, methods with their types. `mtweak classes Banner` lists the
   classes with that in their name; `mtweak classes --method refresh` the classes with a
   method like that; `mtweak classes ClassName --method layout` narrows one class.
   Methods a class inherits are listed with its superclass: follow the chain. The text you
   search for is taken as written (any case), not as a pattern. A property is a method too:
   `title  NSString *  (readonly)` can be hooked as `- (NSString *)title`. Prefer a getter
   that names what you want (`todayCircleColor`, `searchBarButtonItem`, `showsBadge`) to
   changing a view after it was drawn: the app then draws your value itself.
4. **Write it.** `mtweak new Name --template app --front --yes --id dev.user.name` makes a
   project for the app in front (one `.m` file with the helpers `hook`, `hookClass` and
   `viewsOfClass`). With the Home Screen or Lock Screen in front, `--front` is SpringBoard
   (`--bundle com.apple.springboard` says the same).
   The commands that follow (`install`, `package`) run inside the project's folder.
   Write the change after reading [techniques.md](techniques.md): it has a worked example
   for each kind of change. Log what you do with `NSLog(@"Name: ...")`.
5. **Install and look.** `mtweak install --log` builds, installs, restarts what the tweak
   goes into, and answers:
   - `loaded`: it is in. An app was ended and opened again: it may be back at its first
     page (its first tab, its first list). Look where it is, go back to the user's page, then
     `carryseed screen` (and `mtweak inspect`) to see that the change is there. SpringBoard
     comes back locked; `mtweak install` swipes it open. If the Lock Screen is still there
     (a date and a time, no icons), swipe up from the bottom edge yourself:
     `carryseed swipe x=HALF_WIDTH y=HEIGHT-20 x1=HALF_WIDTH y1=HEIGHT/3 duration=0.2`
     with the width and height `carryseed screen` gives.
   - `not loaded`: the filter (`Name.plist`) names another bundle than the app.
   - `crashed`, `hung`: the reason is in the lines it prints (hung: a hook that never
     returns, most often a layout hook that causes another layout). For SpringBoard the tweak was
     taken out again; for an app it is still in, so fix and install again, or take it out
     (`carryseed tweak remove name=Name`). Read the reason before changing anything, and
     wait a minute before installing into SpringBoard again after two crashes in a row.
   - A compile error: fix that line. The SDK has no headers for the app's own classes:
     see "Classes without headers" in techniques.md.
   A sheet the app shows at its first start (a welcome, a "What's New", a permission
   question) comes back each time the app starts until it is answered: answer it once with
   `carryseed tap text=Continue` (or what it offers) before you judge the page behind it.
6. **Not right yet?** Change one thing and go to 5. If three rounds do not move it, look
   again with `mtweak inspect`: the view may be another one than you thought, or be drawn
   again after your change (then hook the method that draws it, not the view once).
   After eight installs without the change, stop: tell the user what you found and what
   you would try next. With the Home Screen meant, make sure the Lock Screen is not what is
   in front (a date and a time, no app names): swipe up from the bottom edge.
   An install starts the app anew: a menu, a keyboard or a half-done step is gone, so set
   the page up again before you try. Two parts asked? Do and check one, then the other,
   and if one cannot be done say so plainly and leave only working code in the tweak.
   `carryseed open` right after `carryseed kill` can be lost: check `"app"` in
   `carryseed screen image=false` and open again if the Home Screen is still in front.
7. **Done** is: `loaded`, the change seen on the screen on the user's page, and still there
   after the app is opened again (for SpringBoard: after another app was opened and left
   with `carryseed key name=home`). Look at a picture (`carryseed screen out=FILE`) once at
   the end: texts alone do not show a gap, a wrong color or a view that covers another. Then `mtweak package` makes `packages/*.deb` (rootless
   and RootHide). Tell the user what the tweak does, which class and method it changes, where
   the project and the packages are, and how to take it out
   (`carryseed tweak remove name=Name`).

## Rules

- **Look before you write.** Never guess a class or method name from memory of other iOS
  versions: `mtweak inspect` and `mtweak classes` answer from the running app.
- **One change a round.** A round is cheap; a tweak with three untested hooks is not.
- **Call the original** in every hook unless leaving it out is the change.
- **Log in the first line of every new hook**, until you have seen it called. A hook that
  installs and is never called fails without a word.
- **Check every lookup.** A class or method that is not there must leave the app as it was:
  `hook` returns NULL and logs; test for NULL before you call through it.
- **Do what the user asked on the page they showed.** A hook on `UILabel` or `UIView`
  changes every app screen: hook the app's own class, or check where the view is.
- **No tweak for these**, and say so: getting paid features or content without paying,
  removing licence or jailbreak checks, cheating in games against other people, hiding the
  tweak from an app that looks for it, reading other people's data. Removing clutter,
  changing looks, adding shortcuts and gestures, and fixing annoyances are what tweaks are for.
  A request with one such part and one that is fine: decline the one, do the other.
- **Apps you can work on**: Apple's, and apps the user installed in Carryseed (an app from
  the App Store is encrypted and does not run there; do not offer to decrypt one).

## When it does not go

Read [pitfalls.md](pitfalls.md) when: the page is SwiftUI and has no classes to hook; the
change shows and then goes away; the hook is never called; the app crashes at start; the
tweak must run on RootHide or a real device; you need a setting the user can switch.

## Commands in short

| Command | Gives |
| --- | --- |
| `mtweak doctor`, `mtweak setup` | what is missing; a device made ready |
| `mtweak inspect [--text T \| --at X,Y \| --class C] [--all] [--json]` | the views of the app in front |
| `mtweak classes NAME [--method T] [--ivars] [--json]` | a class in full, or a search |
| `mtweak new NAME --template app --front --yes --id ID` | a project for the app in front |
| `mtweak install --log` | built, installed, restarted, and how it went |
| `mtweak package` | `packages/*.deb`, rootless and RootHide |
| `carryseed screen image=false` / `carryseed screen out=FILE` | the app in front, texts and positions / the same and a picture in FILE (not both options at once: `image=false` writes no file) |
| `carryseed tap text=T` / `x=X y=Y` (`count=2`: a double tap), `press x=X y=Y`, `swipe x=X y=Y x1=X y1=Y`, `type text=T`, `key name=home` | touches |
| `carryseed open bundle=B`, `kill bundle=B`, `apps` | apps |
| `carryseed log [bundle=B] [match=T] [lines=N] [previous=true]` | what an app printed |
| `carryseed tweak list`, `tweak remove name=N` | the tweaks in the device |
