<!-- SPDX-License-Identifier: MIT -->
# Morph

Four mathematical shapes for the actual Home Screen app icons, in one tweak.
The **Morph app holds the settings**. The **Home Screen holds the effect**.
Wallpaper, widgets, status bar, search and Dock background remain visible.

The settings page uses native UIKit backgrounds, labels and default control colors.

Open Morph to choose Planet, Möbius, Wave or Fold and set size, strength,
optional surface guides and slow rotation. Return Home and tap **◈** to start.
Tap **↺** to restore your icons; hold that small button for Pause or Settings.
There is no full-screen control panel over the desktop.

| Mode | Desktop interaction |
| --- | --- |
| Planet | Drag to spin, release for inertia, pinch to resize |
| Möbius | Turn the half-twisted ribbon while the icons travel along it |
| Wave | Hold to press into the surface, drag the depression, release to recover |
| Fold | Drag horizontally to fold the panels, vertically to tilt |

Use a Home Screen page with at least six visible app icons. Dock icons participate;
widgets are not reshaped. Use one icon-transforming tweak at a time.

## Build and try

Xcode's iOS SDK, Python 3, and a tweak loader such as ElleKit:

```sh
tweaks/Morph/build.sh
python3 tools/mkdeb.py tweaks/Morph build/debs rootless
python3 tools/mkdeb.py tweaks/Morph build/debs roothide
# RootHide (the package includes the settings app):
carryseed tweak install file=build/debs/dev.mtweak.morph_0.1.0_iphoneos-arm64e.deb
```

On RootHide, install its ElleKit and choose SpringBoard in the apps allowed to
load tweaks. Packages are published at <https://mtweak.dev/repo/>; gameplay and
instructions at <https://mtweak.dev/tweaks/morph/>.

Remove with `carryseed tweak remove name=Morph`, or remove `dev.mtweak.morph` in
the device's package manager and restart SpringBoard.

## Projection and restoration

The settings app keeps its own preferences. Bounded, versioned Darwin notification
states carry the configuration to SpringBoard, which also remembers it locally.
No shared container, broad entitlements or writable shared file is needed.
`Configuration.h` defines and validates that message.

`MorphGeometry.h` defines original sphere, half-twisted ribbon, elastic surface
and accordion equations. Tangents orient the icons. Wave and Fold arrange the
visible icons into regular cells, with the Dock appended. The sculpture is framed within the existing app grid, rather than a new stage.
Projected corner bounds keep it away from widgets and system chrome. Perspective at each tile center scales its position and affine tangent frame
onto the actual `SBIconView` backing layer, then the tiles are ordered by depth.
Perspective varies between tiles; each individual tile uses an affine transform.
This is per-tile ordering, rather than polygon-level intersection handling.

The view hierarchy stays with SpringBoard. No icon screenshots or replicas are
created. Only the backing layers temporarily move to the stage. Original layer
parents and ordering, transforms, bounds, centers, masks and alpha are saved
and restored. Parent containers remain visible. Home Screen ancestor gesture recognizers are
temporarily suspended so a Wave hold cannot start Home Screen editing; their
original enabled states return on exit. Closing animates back; app changes, locking
and display changes restore immediately. The saved Home Screen layout is not
written. The display link is invalidated on exit.

A shared `CATransformLayer` initially caused clipping of unrelated controls in
Carryseed; per-tile projective transforms also stretched icons during motion.
Affine tile transforms with center-depth perspective and explicit ordering avoid
those composition paths. The small wireframe describes the same surface as the icons.

## Verification

```sh
cc -std=c11 -Wall -Wextra -Werror tweaks/Morph/test-geometry.c -lm -o /tmp/morph-geometry
/tmp/morph-geometry
```

The geometry test checks the Möbius reversed seam and double cover, 15,444 sampled
surface frames and rotation/projection bounds, front-facing sphere orientation,
and continuity at the accordion folds. It also runs in CI.

Runtime testing uses independent Carryseed iPhone 14 and iPhone Duo disks, iOS
27.2.1, Carryseed 0.18.5, RootHide and ElleKit 1.2-3. Checks cover all modes,
the independent settings app, all four desktop modes, unchanged wallpaper and
widget pixels, absence of full-screen controls, dragging, pause/resume through
the small button menu, original icon positions, original layer state, real icon
taps after exit, settings persistence after restarting the app and Duo display
changes. Screen recordings show the actual running tweak, with idle waits edited
out; MP4s are GitHub Release assets, pinned by `site/media.json`, outside Git.

The package includes the signed Morph settings app as well as the tweak.
The packager preserves app executable permissions in rootless and RootHide packages,
and the install script refreshes application registration with uicache.

Built for arm64 and arm64e, minimum iOS 15. Rootless packages are built, but rootless
runtime loading, physical devices, other iOS versions and coexistence with other
icon-transforming tweaks have not been verified for this release.
