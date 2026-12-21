# Seedling

A small, original icon theme: fourteen of the built-in apps, each a soft gradient with a simple
white mark. Drawn by code (`mkicons.swift`), so there are no pictures in the repository.
[mtweak.dev/tweaks/mosaic](https://mtweak.dev/tweaks/mosaic/)

It is a theme in the IconBundles layout (`Library/Themes/Seedling.theme/IconBundles/BUNDLE-large.png`),
for [Mosaic](../Mosaic/), and for SnowBoard, NeonBoard and Anemone too.

```sh
./build.sh                                             # files/Library/Themes/Seedling.theme
python3 ../../tools/mkdeb.py . ../../build/debs        # the package
```
