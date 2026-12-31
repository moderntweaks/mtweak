# Modern Tweaks

[mtweak.dev](https://mtweak.dev/): how tweaks are made for the iOS of today, a package source
built in the open, and a directory of open-source tweaks.

- **Docs** (`site/docs/`): setting up, the background, and technique notes, each from something
  built and run. **Blog** in `site/blog/`.
- **Source** (`https://mtweak.dev/repo/`): add it in Irisin, Sileo or Zebra. Every package is built by
  CI from `tweaks/` in this repository.
- **Tweaks** (`https://mtweak.dev/tweaks/`, the directory in `site/src/data/directory.json`): open-source tweaks, where to get them, and what we
  saw when we tried them.

**Much less to learn**: open an app's page in Carryseed, run `npx mtweak skill install`,
and tell your coding agent what should change there; it finds the classes, writes the hook and
tries it
([how, and how far it goes](https://mtweak.dev/docs/agent/)). For fun and for learning.

Develop and preview with [Carryseed](https://carryseed.com/) (iOS's user space on an Apple
Silicon Mac); run on Carryseed, on [iDroid](https://idroid.run/), and on jailbroken devices.

Community: [Telegram](https://t.me/moderntweaks), [Discord](https://discord.gg/wBMKzuYubX).

## Layout

| Path | What |
| --- | --- |
| `tweaks/NAME/` | A tweak: `NAME.m`, `NAME.plist` (where it loads), `control` (the package), `build.sh` |
| `ports/` | Open-source tweaks maintained in separate forks; `ports.json` pins the commits built into this source |
| `examples/NAME/` | Examples for the docs: `SpringPlay` is one file built with Xcode alone, `HelloIcons` a Theos project (both from the getting started tutorial) |
| `cli/` | The [`mtweak` command](https://mtweak.dev/docs/cli/) (npm `mtweak`): start, build, package and install a tweak, look into a running app (`inspect`, `classes`), and the skill for coding agents in `cli/skill/` |
| `create-mtweak/` | `npm create mtweak` |
| `tools/mkdeb.py` | Packs a built tweak into a `.deb`, rootless or RootHide, with Python alone |
| `tools/mkrepo.py` | Writes the package source (`Packages`, `Release`) from the packages |
| `tools/mkmeta.py` | Writes what the site takes from the packages' `control` files |
| `site/` | The site, [Docusaurus](https://docusaurus.io/): `docs/`, `blog/`, pages in `src/pages/`, files served as they are in `static/` |
| `tools/build.sh` | All of it, into `build/` |
| `tools/checkmeta.py` | Checks package IDs and the links between the catalog, directory, ports and package controls, and that ports are pinned to full commits; `tools/test_checkmeta.py` tests it |

## Build

Xcode (for the iOS SDK), Python 3, and Node 20 or later for the site:

```sh
tools/build.sh
python3 -m http.server --directory build/site 4173
```

To work on the site alone: `cd site && npm ci && npm start`.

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

## Demo videos

Store video files in the `demo-media` GitHub Release assets. The committed
`site/media.json` pins their URLs, sizes and SHA-256 hashes. Players and download
buttons resolve those logical names directly to GitHub Release URLs. The normal
site build validates the links with `tools/fetch-media.py --check`; it does not
copy videos into the generated website. Small cover images remain with the website
source. The helper can still retrieve and verify media for explicit local use.

Historical animated GIF versions are archived in the same Release, with their
original Git object IDs and download hashes in `site/media-archive.json`. Use a
new asset filename for a changed recording so older pinned builds remain reproducible.
