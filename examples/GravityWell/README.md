<!-- SPDX-License-Identifier: MIT -->
# Gravity Well

A local interactive prototype for real Home Screen icon views. Tap Gravity to
enter, hold anywhere to attract the icons into an orbit, move the touch to move
the well, and release to scatter the icons. They bounce at the screen edges and
spring back to their original transforms. Close restores immediately.

All movable objects are the actual visible SBIconView instances, including the
Dock. No screenshots, replicas or saved icon-order edits. A transparent input
window draws the well, light trails and the small controls. Original clipping
flags and transforms are restored on exit and on scene resignation. The animation
clock pauses while idle.

```sh
./build.sh
carryseed tweak install file=GravityWell.dylib
```

Built with Xcode's iOS SDK for arm64 and arm64e, minimum iOS 15. Tested on an iPhone
Duo in Carryseed 0.18.5, iOS 27.2.1, RootHide and ElleKit, on an isolated device
copy. Twenty real icon views participated. Other models, physical devices and
interaction with other icon-transforming tweaks have not been tested.

This is an experiment for visual review, not a published package or website release.
Original source under MIT.

## Preview verification

Two recorded interactions passed: a stationary five-second hold, and a continuous
moving hold. Both release events were followed by automatic restoration of all
20 icon transforms. After closing, FaceTime, Notes, Clock and Maps labels returned
to their original positions and Notes opened normally. The 40.5-second silent
recording captures the actual Carryseed device with source-frame timestamps.
