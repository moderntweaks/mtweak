# Modern Tweaks

[mtweak.dev](https://mtweak.dev/): how tweaks are made for the iOS of today, a package source
built in the open, and a directory of open-source tweaks.

- **Learn** (`content/learn/`): short notes, each from something built and run.
- **Source** (`https://mtweak.dev/repo/`): add it in Sileo or Zebra. Every package is built by
  CI from `tweaks/` in this repository.
- **Directory** (`content/directory.json`): open-source tweaks, where to get them, and what we
  saw when we tried them.

Develop and preview with [Carryseed](https://carryseed.com/) (iOS's user space on an Apple
Silicon Mac); run on Carryseed, on [iDroid](https://idroid.run/), and on jailbroken devices.

## Layout

| Path | What |
| --- | --- |
| `tweaks/NAME/` | A tweak: `NAME.m`, `NAME.plist` (where it loads), `control` (the package), `build.sh` |
| `tools/mkdeb.py` | Packs a built tweak into a rootless `.deb`, with Python alone |
| `tools/mkrepo.py` | Writes the package source (`Packages`, `Release`) from the packages |
| `tools/mksite.py` | Builds the site from `content/` and `site/` |
| `tools/build.sh` | All of it, into `build/` |

## Build

Xcode (for the iOS SDK) and Python 3:

```sh
tools/build.sh
python3 -m http.server --directory build/site 4173
```

Install a tweak on a Carryseed device while you work on it:

```sh
tweaks/Tumble/build.sh
carryseed tweak install file=tweaks/Tumble/Tumble.dylib
```

## Rules

- Only tweaks whose source is here, or (in the directory) public under an open-source license.
- Nothing that removes protections, payments or licensing, and nothing that exists to hide a
  modified system from apps.
- Nothing of Apple's in the repository: no firmware files, no private headers copied in, no
  screenshots of iOS. Class and method names looked up at run time are fine.
- Say what a thing was tested on.

## License

MIT. Tweaks from other authors keep their own licenses; the directory links to them and does
not host them.

Modern Tweaks is an independent project, not affiliated with or endorsed by Apple or the iDroid
project.
