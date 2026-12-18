# Tumble

The Home Screen's icons follow how the device is held. Tilt an iPhone or an iPad and they pour
to the low side, lean, scatter, ripple or spin; on an iPhone Duo the hinge moves them too.
[mtweak.dev/tweaks/tumble](https://mtweak.dev/tweaks/tumble/)

- One file, `Tumble.m`; hooks nothing; sets only the icons' transforms.
- Settings: tap an empty part of the Home Screen three times (or, from a shell on the device,
  post the notification `dev.mtweak.tumble/panel`). Kept in the preferences domain
  `dev.mtweak.tumble`: `enabled`, `effect` (0 Pour, 1 Lean, 2 Scatter, 3 Wave, 4 Spin),
  `strength` (0.2 to 1.5), `dock`, `hinge`.
- `Preferences.plist` is a page for the Settings app where PreferenceLoader adds one, written
  by `tools/mkprefs.py`.

```sh
./build.sh                                             # Tumble.dylib
carryseed tweak install file=Tumble.dylib              # try it on a Carryseed device
carryseed tilt roll=30                                 # lean the device to the right
python3 ../../tools/mkdeb.py . ../../build/debs        # the package
```

Tested on iOS 27.2.1 in Carryseed: iPhone Duo (both screens) and iPhone 14. Not yet run on an iPad or on a
jailbroken device.
