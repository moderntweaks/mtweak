# Mosaic

A small icon theme engine. It reads the icon themes SnowBoard, NeonBoard and Anemone read
(`Library/Themes/NAME.theme/IconBundles/BUNDLE-large.png`) and puts their icons on the Home
Screen, the Dock, folders and the App Library. Icons only: no masks, fonts, sounds or effects.
For those, use a full engine. [mtweak.dev/tweaks/mosaic](https://mtweak.dev/tweaks/mosaic/)

Developed and previewed in [Carryseed](https://github.com/everettjf/carryseed), which runs
iOS's user space on an Apple Silicon Mac.

- One file, `Mosaic.m`, in SpringBoard alone. On iOS 26 and later SpringBoard draws an app's
  icon as a layer from Icon Services; for an app a theme has an icon for, Mosaic says there is
  none, so SpringBoard asks for an image, and gets the theme's, masked by SpringBoard itself.
  Apps the themes leave out are not touched.
- Which themes: the preferences domain `dev.mtweak.mosaic`, key `Themes`, an array of theme
  names, the first winning; without it, every theme installed, in the order of their names.
  Read when SpringBoard starts.
- [Seedling](../Seedling/) is a small theme to try it with.

```sh
./build.sh                                             # Mosaic.dylib
carryseed tweak install file=Mosaic.dylib              # try it on a Carryseed device
python3 ../../tools/mkdeb.py . ../../build/debs        # the package
```

Tested on iOS 27.2.1 in Carryseed: iPhone 14 and iPhone Duo (both screens), with Seedling. Not yet
run on a jailbroken device.
