<!-- SPDX-License-Identifier: MIT -->
# Wayfarer

An original Home Screen adventure. Move three real app icons into a path, send a small
robot to deliver a seed, and grow a little plant. Tap Trail to start, Try again to try
again, and Close to return to normal Home Screen interaction. The delivery count
is saved locally in SpringBoard's defaults. No account, telemetry or network.

The game moves real SBIconView transforms. Try again and Close restore the original
transforms. The saved Home Screen arrangement is not modified. Choose a page with
at least five visible icons.
There is one crossing. Hinge-controlled play and multiple levels are future work.

```sh
./build.sh
carryseed tweak install file=Wayfarer.dylib
python3 ../../tools/mkdeb.py . ../../build/debs rootless
python3 ../../tools/mkdeb.py . ../../build/debs roothide
```

Tested on iOS 27.2.1, iPhone Duo, Carryseed 0.18.5, RootHide with ElleKit.
Built for iOS 15 and later, arm64 and arm64e. Physical jailbroken devices and other
models have not been tested. Original vector artwork and source under MIT.

[Gameplay and installation](https://mtweak.dev/tweaks/wayfarer/).
