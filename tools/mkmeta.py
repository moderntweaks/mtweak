#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""mkmeta.py: writes what the site takes from the packages: site/src/data/packages.json for the
pages and each package's Sileo depiction under site/static, from the control files, ports/ports.json
and site/src/data/catalog.json. Run before the site is built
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


def catalog_depiction(entry, version, text=None, name=None, source=None):
    """A Sileo depiction for a package in site/src/data/catalog.json."""
    parts = [text or entry["lead"]]
    if entry.get("use") and not text:
        parts.append("**How:** " + " ".join(entry["use"]))
    if entry.get("changes") and not text:
        original = entry["original"]
        via = f", via [{original['via']['name']}]({original['via']['url']})" if original.get("via") else ""
        parts.append(f"**Original:** [{original['name']}]({original['url']}){via}, by {entry['by']}. "
                     "All credit for the tweak goes to its authors. This build changes:\n\n" +
                     "\n".join(f"- {c}" for c in entry["changes"]))
    if entry.get("note") and not text:
        parts.append(entry["note"])
    parts.append("**Before you install:** a tweak runs inside system processes and can hang or crash the Home Screen. "
                 "Install only what you know how to remove. Provided as is, with no warranty.")
    parts.append(" ".join(entry["tested"]))
    rows = [{"class": "DepictionMarkdownView", "markdown": "\n\n".join(parts)},
            {"class": "DepictionSeparatorView"},
            {"class": "DepictionTableTextView", "title": "Version", "text": version},
            {"class": "DepictionTableTextView", "title": "License", "text": entry["license"]},
            {"class": "DepictionTableButtonView", "title": "Source code", "action": source or entry["source"]}]
    if entry.get("original") and not text:
        rows.append({"class": "DepictionTableButtonView", "title": "Original project", "action": entry["original"]["url"]})
    rows.append({"class": "DepictionTableButtonView", "title": "More at mtweak.dev", "action": f"{SITE}/tweaks/{entry['slug']}/"})
    return {"minVersion": "0.1", "class": "DepictionTabView", "tintColor": "#0a84ff",
            "tabs": [{"tabname": "Details", "class": "DepictionStackView", "views": rows}]}


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, indent=1, ensure_ascii=False) + "\n")


def main():
    tumble = control_fields(ROOT / "tweaks/Tumble/control")
    packages = [{"id": "tumble", "name": "Tumble", "version": tumble["Version"], "page": "/tweaks/tumble/",
                 "what": tumble["Description"]}]
    write_json(ROOT / "site/static/tweaks/tumble/sileo.json", sileo_depiction(tumble["Version"]))
    # The others: site/src/data/catalog.json, with versions from their control files (this
    # repository's tweaks) or ports/ports.json (forks of others' tweaks).
    ports = {p["slug"]: p for p in json.loads((ROOT / "ports/ports.json").read_text())}
    for entry in json.loads((ROOT / "site/src/data/catalog.json").read_text()):
        version = ports[entry["slug"]]["version"] if entry.get("port") else control_fields(ROOT / entry["control"])["Version"]
        packages.append({"id": entry["slug"], "name": entry["name"], "version": version,
                         "page": f"/tweaks/{entry['slug']}/", "what": entry["what"]})
        write_json(ROOT / f"site/static/tweaks/{entry['slug']}/sileo.json", catalog_depiction(entry, version))
        also = entry.get("also")
        if also:
            also_version = control_fields(ROOT / also["control"])["Version"]
            packages.append({"id": also["slug"], "name": also["name"], "version": also_version,
                             "page": f"/tweaks/{entry['slug']}/", "what": also["text"]})
            write_json(ROOT / f"site/static/tweaks/{also['slug']}/sileo.json",
                       catalog_depiction(entry, also_version, text=also["text"], source=also["source"]))
    write_json(ROOT / "site/src/data/packages.json", packages)


if __name__ == "__main__":
    main()
