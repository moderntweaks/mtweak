<!-- SPDX-License-Identifier: MIT -->
# Desktop Trampoline

A small playable Home Screen experiment. Three actual Home Screen app icons become springy
platforms for a small original robot. Pull the current highlighted icon down and
sideways, then release to jump. A dotted trajectory previews the same ballistic
motion used in flight. Land on the next icon to keep the checkpoint. A missed
jump brings the traveller back with a parachute. Two hops deliver the seed.

The actual SBIconView transforms stretch and spring. Sprite flight uses gravity
and velocity from the real drag vector, with a descending platform-top collision
check. There is no automatic steering or separate launch button. The saved icon
arrangement is untouched; retry and close restore the original transforms.

```sh
./build.sh
carryseed tweak install file=Trampoline.dylib
```

Tested on an iPhone Duo, iOS 27.2.1, Carryseed 0.18.5, RootHide with ElleKit, on an
isolated copy of the test disk. Mail, Notes and Maps were selected from one visible
row. Twelve checks covered delivery, restart, a missed jump and recovery, inactive
icon input, launcher and icon position restoration, normal app opening and reentry.

Built with the iOS SDK for arm64 and arm64e, minimum iOS 15. This first version
uses one row of three icons. Other models, physical devices and coexistence with
other icon-transforming tweaks have not been tested. The first release is available at https://mtweak.dev/tweaks/trampoline/.
The demo video is hosted as a GitHub Release asset, outside Git history. MIT source and original vector artwork.
