<!-- SPDX-License-Identifier: MIT -->
# First crossing validation

Run on an iPhone Duo, iOS 27.2.1, Carryseed 0.18.5 (161), in a disposable clone
of a stopped test device. RootHide and official ElleKit 1.2-3 loaded Wayfarer
into SpringBoard. Firmware, device disks and private logs are not part of this repository.

The game used the actual Notes, Clock and FaceTime SBIconView instances. Their
positions changed during play, including the empty space left by FaceTime. No
icon images or replacement views were used as the movable objects.

Passed checks:

- Move all three real icons into their target positions and start a journey.
- The traveller reaches the destination and the delivery count advances.
- Try again restores Notes to its original horizontal position and clears the path.
- Close restores the launcher and FaceTime's original position.
- Notes opens normally after leaving the game.
- The game can be reopened.
- A misplaced icon is not accepted as a completed path.

The original icon transforms are restored on retry and close. Saved SpringBoard
icon ordering is not modified. The displayed icon labels and the Home Screen
were checked through Carryseed's screen/OCR interface. The first version was
reworked after feedback to make moving the real app icons the core action.

The project page embeds an unvoiced screen recording of these interactions,
captured from the actual Carryseed device. No simulated gameplay frames are used.

Built with Xcode for arm64 and arm64e, minimum iOS 15. Both rootless and RootHide
packages are generated. Physical jailbroken devices, other models, other tweaks
that transform icons, and hinge-controlled gameplay have not been tested.

The generated dev.mtweak.wayfarer 0.1.0 RootHide .deb was also installed through
Carryseed, and its loadedIn report confirmed SpringBoard. The embedded 55.6-second
video has no audio track and includes icon movement, delivery and return to the
original Home Screen. Metadata checks and the 11 metadata regression tests passed.
