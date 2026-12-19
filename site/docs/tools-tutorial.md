---
title: "Tutorial: a tweak with the tools on the device"
description: "Write a tweak for Notes on the Mac, send it over SSH, look at it with Fila and Inspector, break it and read why in Xrash, then build it again on the device with Apelin."
sidebar_position: 2
---

Write a tweak for Notes on the Mac, send it over SSH, look at it with Fila and Inspector, break it and read why in Xrash, then build it again on the device with Apelin.

[Getting started](getting-started.md) keeps everything on the Mac: build, one command to
install, the log on the Mac. Real tweak work also happens on the device itself: you want to
see where a package put its files, whether the app you aim at is running, and why it crashed,
and sometimes to build with no Mac at hand. The open-source
[tools on the device](setup/tools.md) do that. In this tutorial you will:

1. start a tweak for Notes with `mtweak`,
2. send its package over SSH and install it with `dpkg`, as on a phone,
3. find its files with **Fila** and its process with **Inspector**,
4. break it on purpose and find the line in **Xrash**,
5. look at the package from a shell in **iGhostVT**,
6. and build the same tweak on the device with **Apelin**.

Everything here was run as written on an iPhone Duo with iOS 27.2.1, in Carryseed 0.10.10 to
0.10.12 (`sudo` needs 0.10.11, Inspector's Loaded Modules 0.10.12) with rootless packages, with
`mtweak` 0.2.1.

![Notes with every label in capitals: ALL ON MY IPHONE, NO NOTES](/img/tools-loudnotes.jpg)

## Before you start

- A rootless device with the tools installed: in Carryseed 0.10.12 or later, a device whose
  packages were set up on 0.10, with **Settings > Packages > Rootless** and **Tweaks** on
  ([set up Carryseed](setup/carryseed.md)). Then in Irisin, from OwnGoal Packages, install
  **Fila**, **Inspector**, **Xrash**, **iGhostVT**, **Apelin** and **Apelin Tweak
  Development**, and **OpenSSH** ([Tools on the device](setup/tools.md)).
- Xcode, for the compiler ([Set up the tools](setup/toolchain.md)), and Node.js for `npx`.
- For Apelin, at the end: its toolchain, downloaded once in Apelin (**Settings >
  Toolchains**, **+**, **From Apple…**), 355 MB from Apple.

On a jailbroken device the steps are the same, except where a step says Carryseed. We have
run them only in Carryseed.

## 1. Start the project

```sh
npx mtweak new LoudNotes --template app --bundle com.apple.mobilenotes --id dev.you.loudnotes --yes
cd LoudNotes
```

The `app` template is one `.m` file for an app, with a `hook()` helper that replaces a method
and gives back the original, and a filter (`LoudNotes.plist`) that loads it into Notes only.

**Why Notes, and not Settings?** This tutorial first aimed at Settings, and nothing changed.
Asking the app showed why (in Carryseed, after `npx mtweak setup` once):

```sh
npx mtweak inspect --text General
```

```text
No view holds that text (the page may be SwiftUI).
```

Settings' pages in iOS 27 are drawn by SwiftUI, with no `UILabel` to hook. Notes is still
UIKit. Look before you hook: `inspect` takes a minute and saves an evening
([`mtweak inspect`](cli.md#look-into-an-app-mtweak-setup-inspect-classes)).

## 2. The hook

Replace the end of `LoudNotes.m`, from `__attribute__((constructor))`, with this: every label
in Notes says its text in capitals.

```objc
static void (*original_setText)(UILabel *, SEL, NSString *);
static void my_setText(UILabel *self, SEL _cmd, NSString *text) {
  original_setText(self, _cmd, text.uppercaseString);
}

// Styled text the same way, run by run, so that each run keeps its font and color.
static void (*original_setAttributedText)(UILabel *, SEL, NSAttributedString *);
static void my_setAttributedText(UILabel *self, SEL _cmd, NSAttributedString *text) {
  NSMutableAttributedString *loud = [NSMutableAttributedString new];
  [text enumerateAttributesInRange:NSMakeRange(0, text.length) options:0
                        usingBlock:^(NSDictionary *attributes, NSRange range, BOOL *stop) {
    NSString *part = [text.string substringWithRange:range].uppercaseString;
    [loud appendAttributedString:[[NSAttributedString alloc] initWithString:part attributes:attributes]];
  }];
  original_setAttributedText(self, _cmd, text ? loud : nil);
}

__attribute__((constructor)) static void start(void) {
  NSLog(@"LoudNotes: loaded into %@", NSBundle.mainBundle.bundleIdentifier);
  original_setText = (void *)hook(@"UILabel", @selector(setText:), (IMP)my_setText);
  original_setAttributedText = (void *)hook(@"UILabel", @selector(setAttributedText:), (IMP)my_setAttributedText);
}
```

Two hooks, because a label gets its text one of two ways, and much of iOS sets styled text.

## 3. Send it over SSH, as on a phone

`mtweak install` would put it in with one command. Here it goes the way it goes to a phone:
a package, copied over SSH and installed with `dpkg`.

```sh
npx mtweak package
```

```text
  rootless packages/dev.you.loudnotes_0.0.1_iphoneos-arm64.deb
  roothide packages/dev.you.loudnotes_0.0.1_iphoneos-arm64e.deb
```

**Let your key in, once.** You log in as `mobile`, whose home on a rootless device is
`/var/jb/var/mobile`:

```sh
carryseed push file=$HOME/.ssh/id_ed25519.pub path=/var/root/key.pub
carryseed exec sh="mkdir -p /var/jb/var/mobile/.ssh"
carryseed exec sh="cp /var/root/key.pub /var/jb/var/mobile/.ssh/authorized_keys"
carryseed exec sh="chown -R 501:501 /var/jb/var/mobile/.ssh"
carryseed exec sh="chmod 700 /var/jb/var/mobile/.ssh"
carryseed exec sh="chmod 600 /var/jb/var/mobile/.ssh/authorized_keys"
carryseed forward port=22
```

The last line brings the device's port 22 to this Mac's 10022, for this Mac only. On a phone,
use its address on your network and port 22 instead.

**Copy and install.** `dpkg -i` needs root, so it goes through `sudo`, and `-t` gives `sudo` a
terminal to ask for `mobile`'s password: in Carryseed, iOS's default, `alpine`; on a
jailbroken phone, the one you set for `mobile`.

```sh
scp -P 10022 packages/dev.you.loudnotes_0.0.1_iphoneos-arm64.deb mobile@127.0.0.1:/var/tmp/
ssh -t -p 10022 mobile@127.0.0.1 'sudo dpkg -i /var/tmp/dev.you.loudnotes_0.0.1_iphoneos-arm64.deb'
```

```text
[sudo] password for mobile:
Unpacking dev.you.loudnotes (0.0.1) ...
Setting up dev.you.loudnotes (0.0.1) ...
```

Open Notes: the labels are in capitals, as in the picture at the top. A tweak loads when the
app starts, so if Notes was running, end it first (`ssh -p 10022 mobile@127.0.0.1 'killall
MobileNotes'`, or the app switcher).

## 4. Where it went: Fila

Open **Fila**, choose **Bootstrap** under Places, then **Library**, **MobileSubstrate** and
**DynamicLibraries**. Your two files are there, beside the others the loader reads:

```text
LoudNotes.dylib
LoudNotes.plist
```

Tap `LoudNotes.plist`: Fila shows it as a tree, **Filter**, a dictionary of one item, the
bundle it loads into. When a tweak does not load, this is the first place to look: is the
library there, and does the filter name the right app?

## 5. Is it running: Inspector

Open Notes, then **Inspector**. The list has every process with its CPU and memory; find
**MobileNotes** and tap it for its PID, its parent, its user (`mobile (501)`), its threads
and open files.

Then **Loaded Modules**: every library in the process, about 1,600 in Notes. Tap the search
button and type `LoudNotes`: your library is there, with where it was loaded. That is the proof
the tweak is in the app, not only on the disk (Carryseed 0.10.12 or later; before, Loaded
Modules said "This isn't available on this device").

![Inspector's Loaded Modules for MobileNotes, searched for LoudNotes: LoudNotes.dylib, 1 of 1,593 shown](/img/tools-inspector.jpg)

The tweak's own log line says the same from the Mac:

```sh
carryseed log bundle=com.apple.mobilenotes match=LoudNotes
```

```text
LoudNotes: loaded into com.apple.mobilenotes
```

## 6. Break it, and read why: Xrash

Capitals everywhere is loud. Make it only the first word: replace the two hooks with these.

```objc
// Only the first word of every label in capitals: the range of that word.
static NSRange firstWord(NSString *text) {
  NSRange space = [text rangeOfString:@" "];
  return NSMakeRange(0, space.location);
}

static void (*original_setText)(UILabel *, SEL, NSString *);
static void my_setText(UILabel *self, SEL _cmd, NSString *text) {
  NSRange word = firstWord(text);
  NSString *loud = [text stringByReplacingCharactersInRange:word
                                                 withString:[text substringWithRange:word].uppercaseString];
  original_setText(self, _cmd, loud);
}

static void (*original_setAttributedText)(UILabel *, SEL, NSAttributedString *);
static void my_setAttributedText(UILabel *self, SEL _cmd, NSAttributedString *text) {
  NSMutableAttributedString *loud = [text mutableCopy];
  NSRange word = firstWord(text.string);
  [loud replaceCharactersInRange:word withString:[text.string substringWithRange:word].uppercaseString];
  original_setAttributedText(self, _cmd, loud);
}
```

Set `Version: 0.0.2` in `control`, then package, copy and install as in step 3. Open Notes:
it is gone at once, back to the Home Screen.

Open **Xrash**. The newest report is **MobileNotes, EXC_CRASH (SIGABRT)**. Tap it:

- **What Happened**: an exception was thrown and never caught, so the app aborted.
- **Suspects**: `LoudNotes.dylib`, *on the crashed thread's stack, injected tweak*. Xrash
  names your tweak before you have read a frame.
- **Crashed Thread**: below the frames of the exception machinery, one frame is yours:
  `my_setAttributedText + 160`, in `LoudNotes.dylib`.

![Xrash's report: the abort, and LoudNotes.dylib first among the suspects](/img/tools-xrash.jpg)

The reason is in the same report, and from the Mac in `carryseed crash show`:

```text
reason: '-[NSTaggedPointerString substringWithRange:]: Range {0, 9223372036854775807} out of bounds
```

9223372036854775807 is `NSNotFound`. A label of one word has no space, so `rangeOfString:`
found nothing and its location was `NSNotFound`. Fix it in `firstWord`:

```objc
  NSRange space = [text rangeOfString:@" "];
  if (space.location == NSNotFound) return NSMakeRange(0, text.length);  // one word: all of it
  return NSMakeRange(0, space.location);
```

`Version: 0.0.3`, package, copy, install. Notes opens with **ALL** on My iPhone, **NO** Notes.

## 7. A shell on the device: iGhostVT

Open **iGhostVT**. It is a shell as `mobile`, with Procursus's tools:

```sh
dpkg -s dev.you.loudnotes | head -3
dpkg -L dev.you.loudnotes
```

```text
Package: dev.you.loudnotes
Status: install ok installed
Section: Tweaks
…
/var/jb/Library/MobileSubstrate/DynamicLibraries/LoudNotes.dylib
/var/jb/Library/MobileSubstrate/DynamicLibraries/LoudNotes.plist
```

Reading works as `mobile`; installing and removing go through `sudo`, as in step 3.

## 8. Build it on the device: Apelin

Apelin compiles inside iOS with Apple's Command Line Tools, and packages the result. It is
built around an agent that writes the code if you sign in to a model provider; here you bring
the code yourself.

1. Take out the package built on the Mac first, or the two would own the same file:

   ```sh
   ssh -t -p 10022 mobile@127.0.0.1 'sudo dpkg -r dev.you.loudnotes'
   ```

2. In Apelin, tap **+**, then **New Project**. Tap **Objective-C Tweak** first, then type the
   name, `LoudNotes`, and tap **Create**. (Typing the name first left the keyboard over the
   template, and Return made an empty workspace.)
3. The project is a folder: `/var/mobile/Documents/wiki.qaq.apelin/Projects/LoudNotes`, with
   `apelin-project.json` and `Sources/Tweak.m`. Put your source in place of the template's,
   and point the filter at Notes:

   ```sh
   P=/var/mobile/Documents/wiki.qaq.apelin/Projects/LoudNotes
   scp -P 10022 LoudNotes.m mobile@127.0.0.1:$P/Sources/Tweak.m
   ssh -p 10022 mobile@127.0.0.1 "sed -i 's/\"com.apple.springboard\"/\"com.apple.mobilenotes\"/' $P/apelin-project.json"
   ```

   Without a Mac, Apelin's **…** menu has **Open in iGhostVT** and **Open in Fila** for the
   same folder.
4. From the **…** menu, choose **Distribute…**, then **rootless**, then **Build**. It asks
   **Build Anyway?** because the package still has the template's name, description and
   author; for a test, build. Five steps later it is ready:

   ![Apelin's build: Preparing, Compiling, Packaging, Verifying Package, Ready to Distribute](/img/tools-apelin.jpg)

5. Tap **Distribute**, **Share Package**, and choose **Irisin**. Irisin opens the package:
   **Install**, **Confirm**, **Open Queue**, **Execute**.

Open Notes: the first words are in capitals again, from a library compiled on the device
(`dpkg -l` lists it as `local.apelin.loudnotes`, *Built on this device with Apelin*).

## Clean up

```sh
ssh -t -p 10022 mobile@127.0.0.1 'sudo dpkg -r local.apelin.loudnotes'
```

To take your key out again: `carryseed exec sh="rm -rf /var/jb/var/mobile/.ssh /var/root/key.pub"`.

The forward to port 10022 ends when the device stops.

## What was tried, and what was not

Run on an iPhone Duo in Carryseed, rootless: every step above, in this order, in 0.10.10 with
a root login where the steps now use `sudo`; then in 0.10.11 the `mobile` login and `sudo` of
steps 3 and 8.

Not tried: a jailbroken device; a RootHide device; Apelin's agent writing the code (it needs a
model provider you sign in to); Swift. Inspector's **Loaded Modules** was tried in 0.10.12.

## Next

- [Tools on the device](setup/tools.md): each tool, its project and its license.
- [The loop](techniques/loop.md): the fast way, when you do not need to see the device from
  inside.
- [Hooks](background/hooks.md): what `hook()` does, and Logos for the same in Theos.
