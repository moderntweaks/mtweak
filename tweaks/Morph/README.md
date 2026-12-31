<!-- SPDX-License-Identifier: MIT -->
# Morph

Four mathematical shapes for the actual Home Screen app icons, in one tweak.
Tap **Morph**, choose a mode, and **Close** to bring the icons home.

| Mode | Interaction |
| --- | --- |
| Planet | Drag to spin, release for inertia, pinch or use the slider to resize |
| Möbius | Turn the half-twisted ribbon while the icons travel along it; pinch to resize |
| Wave | Hold to press into the surface, drag the depression, release to recover |
| Fold | Drag horizontally to fold the panels, vertically to tilt; slider changes fold intensity |

Pause holds the automatic motion. A mode switch animates from the current shape
and starts with a suitable default framing. The last selected mode is remembered.
Use a Home Screen page with at least six visible app icons. Dock icons participate;
widgets are not reshaped. Use one icon-transforming tweak at a time.

## Build and try

Xcode's iOS SDK, Python 3, and a tweak loader such as ElleKit:

```sh
tweaks/Morph/build.sh
python3 tools/mkdeb.py tweaks/Morph build/debs rootless
python3 tools/mkdeb.py tweaks/Morph build/debs roothide
carryseed tweak install file=tweaks/Morph/Morph.dylib
```

On RootHide, install its ElleKit and choose SpringBoard in the apps allowed to
load tweaks. Packages are published at <https://mtweak.dev/repo/>; gameplay and
instructions at <https://mtweak.dev/tweaks/morph/>.

Remove with `carryseed tweak remove name=Morph`, or remove `dev.mtweak.morph` in
the device's package manager and restart SpringBoard.

## Projection and restoration

`MorphGeometry.h` defines original sphere, half-twisted ribbon, elastic surface
and accordion equations. Tangents orient the icons. Wave and Fold arrange the
visible icons into regular cells, with the Dock appended. Wide displays stretch
the surfaces; projected corner bounds keep the sculpture out of the controls. Perspective at each tile center scales its position and affine tangent frame
onto the actual `SBIconView` backing layer, then the tiles are ordered by depth.
Perspective varies between tiles; each individual tile uses an affine transform.
This is per-tile ordering, rather than polygon-level intersection handling.

The view hierarchy stays with SpringBoard. No icon screenshots or replicas are
created. Only the backing layers temporarily move to the stage. Original layer
parents and ordering, transforms, bounds, centers, masks, alpha and parent
visibility are saved and restored. Home Screen ancestor gesture recognizers are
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
dragging, pause/play, switching while paused, resizing, mode persistence, returning
all app labels and positions, checking the Home Screen after a Wave hold,
restoring original layer state, normal app opening
and locking. Additional checks exercise native two-finger input and Duo display
changes. Screen recordings show the actual running tweak, with idle waits edited
out; MP4s are GitHub Release assets, pinned by `site/media.json`, outside Git.

Built for arm64 and arm64e, minimum iOS 15. Rootless packages are built, but rootless
runtime loading, physical devices, other iOS versions and coexistence with other
icon-transforming tweaks have not been verified for this release.
