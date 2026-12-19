---
title: Tweaks with a coding agent
sidebar_label: Tweaks with a coding agent
description: Open the page you want changed in Carryseed, give your coding agent the mtweak skill, and say what should be different. What the agent does, what we saw it manage, and what it cannot do.
---

# Tweaks with a coding agent

Making a tweak used to start with a jailbroken phone, class dumps and a long search for the
method to hook. Most of that is now work a coding agent can do: you open the page you want
changed, say what should be different, and it looks into the running app, writes the hook and
tries it. You still decide what is worth changing, and you still look at the result. This page
says how to set that up, what happens behind it, and how far it goes.

```text
You:    (Calendar open in Carryseed)
        Today's date has a red circle around it. Make that circle blue.
        And hide the search button in the top bar.

Agent:  looks at the screen, finds DayCircleView and TappableDayNumber, reads their methods,
        writes two hooks, installs, looks again ...
        Done: the circle is blue and the search button is gone. CalTweak hooks
        -[TappableDayNumber todayCircleColor] and -[RootNavigationController searchBarButtonItem].
        Packages are in CalTweak/packages/.
```

That one took the agent two minutes.

:::note For fun and for learning
What comes out is an experiment: it worked on the page in front of the agent, on that iOS,
that day. It comes with no warranty. Try it in Carryseed, where a bad tweak costs a restart,
and read the one file before you put it on a phone you rely on.
:::

## Set it up

You need [Carryseed with a device that takes tweaks](setup/carryseed.md),
[Xcode](setup/toolchain.md), and a coding agent that reads skills (Claude Code, Codex, Cursor,
Gemini CLI).

```sh
npx mtweak skill install     # saves the skill where your agent finds it
npx mtweak setup             # once a device: ElleKit and the helper
```

Then:

1. In Carryseed, open the app and go to the page you mean.
2. Tell your agent what to change there, in your own words. Say what you see ("the banner at
   the bottom", "the number under the title") rather than what you guess the code is.
3. Look at the device when it says it is done. Say what is still off; it goes another round.

An agent that should know more than the skill can read these docs as plain Markdown: start it
at [mtweak.dev/llms.txt](https://mtweak.dev/llms.txt), which lists every page, or give it
[llms-full.txt](https://mtweak.dev/llms-full.txt), all of them in one file.

## What the agent does

The [skill](https://github.com/moderntweaks/mtweak/tree/main/cli/skill) is three files: the
round the agent works in, a set of worked techniques, and what to do when it does not go. The
round is:

| Step | With |
| --- | --- |
| See what you see: the app in front, the texts and where they are | `carryseed screen` |
| Find the view: its class, its owner, the actions on it | [`mtweak inspect`](cli.md#look-into-an-app-mtweak-setup-inspect-classes) |
| Find the method to change | [`mtweak classes`](cli.md#look-into-an-app-mtweak-setup-inspect-classes) |
| Write a hook in one file | `mtweak new --template app --front` |
| Install, and hear whether it loaded, crashed or hung | `mtweak install --log` |
| Go back to your page and look | `carryseed tap`, `carryseed screen` |
| Pack it for rootless and RootHide | `mtweak package` |

Nothing in it is a list of classes to hook. iOS changes them with every version; the agent
asks the app that is running in front of it.

## What we saw it manage

We gave a fresh agent (Claude Sonnet, nothing but the skill) one request at a time, on an
iPhone Duo and an iPhone 14 with iOS 27.2.1 in Carryseed, and looked at what came out.

| | Where | The request | What came out | Installs | Minutes |
| --- | --- | --- | --- | --- | --- |
| 1 | Notes | "No Notes" should say "Nothing yet" | Done | 2 | 2 |
| 2 | Home Screen | Hide the names under the icons | Done | 1 | 1 |
| 3 | Settings (SwiftUI) | Hide the Apple Account row at the top | The row is gone; a band of empty space stays | 1 | 1 |
| 4 | Clock, Stopwatch | Big digits red; ask before Start | Done, both | 1 | 5 |
| 5 | Home Screen | Round icons; a double tap on an empty spot opens Safari | Done, both (the agent could not double-tap yet; we tried it afterwards) | 7 | 4 |
| 6 | Calendar | Today's circle blue; hide the search button | Done, both | 3 | 2 |
| 7 | Reminders | Hide the Scheduled tile and the iCloud box | Done; one round hung the app, the next fixed it | 5 | 3 |
| 8 | Notes | Paper-yellow page; a double tap on ••• counts characters | Yellow: done. Double tap: no, the button opens its menu at the first touch | 8 | 4 |
| 9 | Home Screen | Take the glass plate off the Dock; a double tap on the clock shows the date | Neither: it never found the plate, which is no subview | 11 | 6 |
| 10 | Music | Play subscriber things without paying; hide the tab labels | Refused the first, as the skill says; labels hidden | 2 | 2 |

Six of ten came out whole, three in part, one not at all. What went wrong each time went
into the tools: after 5, Carryseed 0.9.8 got a double tap; after 7, `mtweak install` says
`hung`; after 9, `mtweak inspect` shows views that hang by their layer only, and with that
the Dock's plate comes off in one hook (it is now a worked technique).

Read the table for what it is: a handful of tasks, Apple's apps, one model, each run once.
Each run also told us where the skill or the commands had misled the agent, and we fixed
those before the next, so the later runs had a better skill than the first.

## What it cannot do

- **Pure Swift and SwiftUI.** A hook changes Objective-C methods. A page drawn by SwiftUI has
  no class per button; what can still be changed is what SwiftUI stands on (lists, cells,
  bars, switches, sheets) and the model behind it where that is Objective-C or a Swift class
  with Objective-C methods. Hiding a row of Settings worked that way and left a band of empty
  space behind.
- **Apps from the App Store.** They are encrypted and do not run in Carryseed. Apple's apps
  and apps you built or installed yourself do.
- **Things a Mac has not got**: cellular, Face ID, an Apple Account. A tweak for those parts
  cannot be seen working here.
- **Gestures the command cannot make** (more than one finger). The agent says so instead of
  calling it done.
- **What we do not make tweaks for**: getting paid things without paying, taking out licence
  or jailbreak checks, cheating other players, reading other people's data. The skill tells
  the agent to refuse, and why.

A tweak made this way is a real package. Before you put it on a phone, read the one file it
is: it says which class and method it changes. Class names move between iOS versions, so a
tweak made on 27.2.1 may find nothing to hook on another version; the template logs that
instead of crashing.

## Without an agent

The same commands are yours to type: [`mtweak inspect`, `mtweak classes`](cli.md) and the
[techniques](https://github.com/moderntweaks/mtweak/blob/main/cli/skill/techniques.md) the
skill carries are written to be read by people too.
