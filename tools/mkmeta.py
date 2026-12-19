#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""mkmeta.py: writes what the site takes from the packages' control files: site/src/data/packages.json
for the pages and each package's Sileo depiction under site/static. Run before the site is built
(npm run build does it). Python alone."""
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
SITE = "https://mtweak.dev"
GITHUB = "https://github.com/moderntweaks/mtweak"


def control_fields(path):
    out = {}
    for line in path.read_text().splitlines():
        if line[:1] not in " \t" and ":" in line:
            key, value = line.split(":", 1)
            out[key] = value.strip()
    return out


def sileo_depiction(version):
    text = ("Tilt an iPhone or an iPad and the Home Screen's icons pour to the low side, lean, scatter, ripple or spin. "
            "On an iPhone Duo the hinge moves them too.\n\n**Settings:** tap an empty part of the Home Screen three times.\n\n"
            "**Before you install:** a tweak runs inside system processes and can hang or crash the Home Screen. "
            "Install only what you know how to remove. Provided as is, with no warranty.\n\n"
            "Tested on iOS 27.2.1 in Carryseed (iPhone Duo, iPhone 14, iPad mini). Built for iOS 15 and later.")
    return {"minVersion": "0.1", "class": "DepictionTabView", "tintColor": "#0a84ff", "tabs": [{
        "tabname": "Details", "class": "DepictionStackView", "views": [
            {"class": "DepictionMarkdownView", "markdown": text},
            {"class": "DepictionSeparatorView"},
            {"class": "DepictionTableTextView", "title": "Version", "text": version},
            {"class": "DepictionTableTextView", "title": "License", "text": "MIT"},
            {"class": "DepictionTableButtonView", "title": "Source code", "action": GITHUB + "/tree/main/tweaks/Tumble"},
            {"class": "DepictionTableButtonView", "title": "More at mtweak.dev", "action": SITE + "/tweaks/tumble/"}]}]}


def main():
    tumble = control_fields(ROOT / "tweaks/Tumble/control")
    packages = [{"id": "tumble", "name": "Tumble", "version": tumble["Version"], "page": "/tweaks/tumble/",
                 "what": tumble["Description"]}]
    data = ROOT / "site/src/data/packages.json"
    data.parent.mkdir(parents=True, exist_ok=True)
    data.write_text(json.dumps(packages, indent=1) + "\n")
    depiction = ROOT / "site/static/tweaks/tumble/sileo.json"
    depiction.parent.mkdir(parents=True, exist_ok=True)
    depiction.write_text(json.dumps(sileo_depiction(tumble["Version"]), indent=1) + "\n")


if __name__ == "__main__":
    main()
