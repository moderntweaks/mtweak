---
title: The mtweak command
sidebar_label: mtweak command
description: Start a tweak from a template, build it, pack it for rootless and RootHide, and put it into a Carryseed device.
---

# The `mtweak` command

One command for the steps the other pages do by hand: start a project from a template, build
it, pack it, and put it into a device.

```sh
mtweak new MyTweak        # a project from a template
cd MyTweak
mtweak install            # build it, put it into a Carryseed device, say how it went
mtweak package            # a rootless and a RootHide .deb
```

And for finding what to change, in the app that is in front on the device:

```sh
mtweak inspect --text "No Notes"     # which view shows this, and who owns it
mtweak classes ICToolbarSummaryView  # what that class can do: the methods to hook
```

With [the skill](agent.md), a coding agent does all of it from a sentence.

## Get it

Nothing to install: `npx` runs it straight from npm.

```sh
npx mtweak new MyTweak    # a project from a template
cd MyTweak
npx mtweak install        # build it, put it into a Carryseed device
npx mtweak package        # a rootless and a RootHide .deb
npx mtweak doctor         # what this Mac has and lacks
```

Or install it once and leave `npx` out, as the rest of this page does:

```sh
npm install -g mtweak
```

`npm create mtweak MyTweak` (or `bun create mtweak MyTweak`) is another way to write
`npx mtweak new MyTweak`.

It is [`mtweak` on npm](https://www.npmjs.com/package/mtweak) and runs on Node 20 or later.

It builds with Xcode's iOS SDK, the same as [the toolchain page](setup/toolchain.md) describes.
`mtweak doctor` says what is there and what is missing:

```text
ok      Xcode's iOS SDK  27.2
ok      codesign
—       Theos  THEOS is not set. Only for the theos template: ...
ok      carryseed command  carryseed
ok      Packages on the device  rootless
ok      Tweaks on the device  PreferenceLoader
```

## Start: `mtweak new`

```sh
mtweak new [NAME] [--template reach|hook|app|theos] [--id dev.you.name] [--bundle com.apple.springboard | --front] [--dir FOLDER] [--yes]
```

It asks for what you leave out; `--yes` takes the defaults instead of asking.
`--front` makes it a tweak for the app that is in front on the Carryseed device.

| Template | What you get | Needs |
| --- | --- | --- |
| `reach` | One `.m` file that finds the views on screen, logs their classes and changes some. No hooks. | Xcode |
| `hook` | One `.m` file that replaces a method with the Objective-C runtime and calls the original. | Xcode |
| `app` | One `.m` file for an app, empty but for the helpers a hook needs (`hook`, `hookClass`, `viewsOfClass`). | Xcode |
| `theos` | A `Makefile` and a `Tweak.x` with the same hook in Logos. | Xcode and [Theos](setup/theos.md) |

Every project has the tweak's filter (`NAME.plist`, the app it loads into), the package's
`control` file, and `mtweak.json`:

```json
{
  "name": "MyTweak",
  "build": "clang",
  "sources": ["MyTweak.m"],
  "frameworks": ["Foundation", "UIKit", "CoreGraphics"],
  "minimum": "15.0"
}
```

`build` is `clang` (this command compiles `sources`) or `theos` (it runs `make`). Add a file to
`sources` or a framework to `frameworks` when you need one.

## Build: `mtweak build`

Makes `build/NAME.dylib`: arm64e and arm64, signed ad hoc. For a Theos project it runs `make`
and takes the library from `.theos/obj`.

## Install: `mtweak install`

Builds, then gives the tweak to a [Carryseed device](setup/carryseed.md) with
`carryseed tweak install`, and tells you what SpringBoard did with it:

```text
==> Building MyTweak (MyTweak.m)
==> Installing MyTweak with carryseed
  com.apple.springboard: restarted
  SpringBoard: loaded  SpringBoard is up with the tweak in it.
```

| It says | It means |
| --- | --- |
| `loaded` | SpringBoard is up with the tweak in it. |
| `not loaded` | SpringBoard is up without it: check the filter and the library's arm64e slice. |
| `crashed` | SpringBoard ended with it twice. Carryseed took the tweak out again; the last lines it printed are shown. |
| `hung` | SpringBoard never came up. Carryseed took the tweak out again. |
| `not restarted` | No SpringBoard came back. iOS restarts itself when SpringBoard crashes three times in about a minute (a second crashing tweak right after the first does it), and a Carryseed device then stops: start it again. |

The command ends with status 1 for anything but `loaded`, so a script or an agent can tell.

A tweak for an app ends that app. `mtweak install` opens it again and says `loaded`,
`not loaded` or `crashed` for it, with what the tweak logged. The app is back at its first
page. After a tweak for SpringBoard the device comes up locked, and the command swipes it open.

- `--log` also shows what the tweak logged (the lines with its name in them).
- `--deb` installs the rootless package instead of the two loose files, as a user would get it.
- `--device NAME` picks the device when more than one runs.

The device has to be rootless with **Develop** on. On a RootHide device only packages install:
make them with `mtweak package` and install the `arm64e` one with `carryseed tweak install`.
On a jailbroken device, install the package [yourself](setup/device.md).

## Look into an app: `mtweak setup`, `inspect`, `classes`

These three answer the question a tweak starts with: which class draws that, and what can I
hook on it? They ask the app itself, running in a [Carryseed device](setup/carryseed.md).

```sh
mtweak setup
```

Once a device: ElleKit, and a small helper tweak (MTweakAgent) that goes into every app and
answers the other two. SpringBoard has it at once; an app has it from its next start.

```sh
mtweak inspect [--text TEXT | --at X,Y | --class NAME] [--all] [--json] [--bundle ID] [--device NAME]
```

The views of the app in front. Each line is a view: its class (and the UIKit class it is a
kind of), its position in the numbers `carryseed` taps with, its text, the view controller
that owns it, and the actions and gestures the app put on it. Containers that say nothing
are folded (`…3` is three of them).

```text
com.apple.mobilenotes  383 views in 3 windows; positions are carryseed's (1568x1103), 1.65 a point

window ICWindow level 0
controllers:
  ICMainSplitViewController
    UINavigationController
      ICNoteBrowseViewController
...
        …3 _UINavigationBarHostedViewContainer  (UIView)  0,40 561x96
          …2 ICToolbarSummaryView  (UICollectionReusableView)  132,76 297x36
            …1 UILabel  132,82 106x30  "No Notes"  id note count label
```

- `--text` gives the views with that text, each with the way down to it from its window.
  Where no view holds the text (a page drawn by SwiftUI, an icon's name), it gives the views
  at the place where `carryseed screen` reads the text.
- `--at X,Y` gives the views at a position, the smallest first.
- `--class` gives the views or controllers with that in their class name.
- `--all` leaves nothing out; `--json` is the helper's answer as it came.

```sh
mtweak classes NAME [--method TEXT] [--ivars] [--json] [--bundle ID] [--device NAME]
```

A class by its exact name, as it is in the running app: superclasses, protocols, properties
and methods, each method written as you would declare it.

```text
ICNoteBrowseViewController  in MobileNotes, loaded in com.apple.mobilenotes
  : ICNoteResultsViewController : ICBaseViewController : ICNAViewController : UIViewController : UIResponder : NSObject

instance methods
  - (void)viewDidAppear:(BOOL)a1
  - (void)viewDidLayoutSubviews
  - (void)viewDidLoad
```

A name that is no class is a search: the classes with that text in their name.
`--method TEXT` alone finds the classes that have a method like that; with a class, it
narrows the class's list.

What these read is what the app's own process has loaded, through UIKit and the Objective-C
runtime, on your device, when you ask. Nothing of it is kept or shipped. Apps written
without UIKit and app extensions do not answer; pure Swift functions are not listed (see
[the skill's notes on SwiftUI](agent.md#what-it-cannot-do)).

## The skill: `mtweak skill`

```sh
mtweak skill                 # print it
mtweak skill install         # save it for each coding agent this Mac has (Claude Code, Codex, Cursor, Gemini)
mtweak skill install --for claude
mtweak skill install --dir FOLDER
```

[A tweak from a sentence](agent.md) says what it is for.

## Pack: `mtweak package`

```sh
mtweak package [--scheme rootless|roothide]
```

Makes both kinds from the one library, in `packages/`:

```text
  rootless packages/dev.you.mytweak_0.0.1_iphoneos-arm64.deb
  roothide packages/dev.you.mytweak_0.0.1_iphoneos-arm64e.deb
```

It reads `control` (written for rootless; the architecture is changed for RootHide), the
filter, and if they are there `Preferences.plist` (PreferenceLoader's page) and the scripts
`postinst`, `prerm`, `postrm`. It warns when the source names `/var/jb`, which is not where
RootHide keeps its files ([Rootless and RootHide](background/rootless-roothide.md)). With
`SOURCE_DATE_EPOCH` set, the same source gives the same package, byte for byte.

## What was tried

On an iPhone Duo in Carryseed 0.9.3, rootless: each template was started with `mtweak new`,
installed with `mtweak install` and came up `loaded` with its log lines; the `hook` and `theos`
templates made the icons half transparent; `mtweak install --deb` installed the package; a
tweak that raises an exception in its constructor was reported `crashed` and taken out. The
RootHide package from `mtweak package` installed and loaded on a RootHide iPhone 14 in
Carryseed.

Not tried: a jailbroken device, and Linux (a Theos project should build there; `reach` and
`hook` need Xcode).
