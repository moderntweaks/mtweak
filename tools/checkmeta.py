#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Check that hosted packages, their pages, and the directory agree."""
import json
import pathlib
import sys

from mkmeta import control_fields

ROOT = pathlib.Path(__file__).resolve().parent.parent


def load(path):
    return json.loads((ROOT / path).read_text())


def check():
    errors = []
    catalog = load("site/src/data/catalog.json")
    directory = load("site/src/data/directory.json")
    ports = load("ports/ports.json")
    by_slug = {}
    by_port = {}
    by_name = {}
    package_ids = set()

    for port in ports:
        slug = port["slug"]
        if slug in by_port:
            errors.append(f"ports: duplicate slug {slug}")
        by_port[slug] = port
    for item in directory:
        name = item["name"]
        if name in by_name:
            errors.append(f"directory: duplicate name {name}")
        by_name[name] = item

    def own_package(package, control, label):
        path = ROOT / control
        if not path.is_file():
            errors.append(f"{label}: missing control file {control}")
            return
        fields = control_fields(path)
        if fields.get("Package") != package:
            errors.append(f"{label}: package ID differs from {control}")
        if not fields.get("Version"):
            errors.append(f"{label}: {control} has no Version")

    for entry in catalog:
        slug, name, package = entry["slug"], entry["name"], entry["package"]
        if slug in by_slug:
            errors.append(f"catalog: duplicate slug {slug}")
        by_slug[slug] = entry
        if package in package_ids:
            errors.append(f"catalog: duplicate package ID {package}")
        package_ids.add(package)
        listing = by_name.get(name)
        if listing is None:
            errors.append(f"{slug}: missing directory entry for {name}")
        else:
            for key, expected in (("page", f"/tweaks/{slug}/"), ("source", entry["source"]), ("license", entry["license"])):
                if listing.get(key) != expected:
                    errors.append(f"{slug}: directory {key} differs from catalog")
        if entry.get("port"):
            port = by_port.get(slug)
            if port is None:
                errors.append(f"{slug}: missing ports.json entry")
            else:
                if port["package"] != package:
                    errors.append(f"{slug}: package ID differs from ports.json")
                if not port.get("commit") or not port.get("version"):
                    errors.append(f"{slug}: port needs a commit and version")
        else:
            if slug in by_port:
                errors.append(f"{slug}: ports.json entry lacks catalog port flag")
            own_package(package, entry["control"], slug)
        also = entry.get("also")
        if also:
            if also["package"] in package_ids:
                errors.append(f"{slug}: duplicate related package ID {also['package']}")
            package_ids.add(also["package"])
            own_package(also["package"], also["control"], also["slug"])

    for slug in by_port.keys() - by_slug.keys():
        errors.append(f"{slug}: port has no catalog entry")
    tumble = control_fields(ROOT / "tweaks/Tumble/control")
    if tumble.get("Package") in package_ids:
        errors.append("Tumble: duplicate package ID")
    listing = by_name.get("Tumble")
    if not listing or listing.get("page") != "/tweaks/tumble/":
        errors.append("Tumble: missing directory page")
    catalog_names = {entry["name"] for entry in catalog}
    for item in directory:
        if item.get("get") == "/repo/" and item["name"] != "Tumble" and item["name"] not in catalog_names:
            errors.append(f"{item['name']}: hosted directory entry has no catalog package")
    return errors


if __name__ == "__main__":
    problems = check()
    if problems:
        for problem in problems:
            print(f"metadata: {problem}", file=sys.stderr)
        sys.exit(1)
    print("metadata: catalog, ports, controls and directory agree")
