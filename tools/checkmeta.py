#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Check that hosted packages, their pages, and the directory agree.
tools/test_checkmeta.py breaks each of these on purpose."""
import json
import pathlib
import re
import sys

from mkmeta import control_fields

ROOT = pathlib.Path(__file__).resolve().parent.parent


# A port is built from one commit, named in full: a branch, a tag or a short name can come to
# mean other code, which would then go into the source with nobody having looked at it.
COMMIT = re.compile(r"[0-9a-f]{40}")
FORK = re.compile(r"moderntweaks/[A-Za-z0-9._-]+")
# What dpkg takes for a version and a package ID.
VERSION = re.compile(r"(\d+:)?\d[A-Za-z0-9.+~-]*")
PACKAGE = re.compile(r"[a-z0-9][a-z0-9.+-]+", re.IGNORECASE)


def load(path):
    return json.loads((ROOT / path).read_text())


def lacking(entries, keys, label, errors):
    """The entries that have all of `keys`; the others are errors, and are not looked at further."""
    whole = []
    for number, entry in enumerate(entries, 1):
        missing = [key for key in keys if not entry.get(key)]
        if missing:
            errors.append(f"{label}: {entry.get('slug') or entry.get('name') or f'entry {number}'} has no {', '.join(missing)}")
        else:
            whole.append(entry)
    return whole


def check():
    errors = []
    catalog = load("site/src/data/catalog.json")
    directory = load("site/src/data/directory.json")
    ports = load("ports/ports.json")
    by_slug = {}
    by_port = {}
    by_name = {}
    package_ids = set()
    controls = set()
    catalog = lacking(catalog, ("slug", "name", "package", "source", "license", "what", "lead"), "catalog", errors)
    directory = lacking(directory, ("name",), "directory", errors)
    ports = lacking(ports, ("slug", "fork", "commit", "package", "version", "icon"), "ports", errors)
    if errors:
        return errors  # (what follows would only repeat it)

    for port in ports:
        slug = port["slug"]
        if slug in by_port:
            errors.append(f"ports: duplicate slug {slug}")
        by_port[slug] = port
        if not COMMIT.fullmatch(port["commit"]):
            errors.append(f"ports: {slug} is pinned to \"{port['commit']}\", not to a commit in full (40 hex digits)")
        if not FORK.fullmatch(port["fork"]):
            errors.append(f"ports: {slug} is built from {port['fork']}, not from a fork of moderntweaks")
        if not VERSION.fullmatch(port["version"]):
            errors.append(f"ports: {slug} has the version \"{port['version']}\", which dpkg does not take")
    for item in directory:
        name = item["name"]
        if name in by_name:
            errors.append(f"directory: duplicate name {name}")
        by_name[name] = item

    def own_package(package, control, label):
        path = ROOT / control
        controls.add(path)
        if not path.is_file():
            errors.append(f"{label}: missing control file {control}")
            return
        fields = control_fields(path)
        if fields.get("Package") != package:
            errors.append(f"{label}: package ID differs from {control}")
        if not fields.get("Version"):
            errors.append(f"{label}: {control} has no Version")
        elif not VERSION.fullmatch(fields["Version"]):
            errors.append(f"{label}: {control} has the version \"{fields['Version']}\", which dpkg does not take")
        if not fields.get("Description"):
            errors.append(f"{label}: {control} has no Description")

    for entry in catalog:
        slug, name, package = entry["slug"], entry["name"], entry["package"]
        if slug in by_slug:
            errors.append(f"catalog: duplicate slug {slug}")
        by_slug[slug] = entry
        if package in package_ids:
            errors.append(f"catalog: duplicate package ID {package}")
        package_ids.add(package)
        if not PACKAGE.fullmatch(package):
            errors.append(f"{slug}: \"{package}\" is no package ID")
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
        else:
            if slug in by_port:
                errors.append(f"{slug}: ports.json entry lacks catalog port flag")
            if entry.get("control"):
                own_package(package, entry["control"], slug)
            else:
                errors.append(f"{slug}: catalog names no control file")
        also = entry.get("also")
        if also:
            if also["package"] in package_ids:
                errors.append(f"{slug}: duplicate related package ID {also['package']}")
            package_ids.add(also["package"])
            own_package(also["package"], also["control"], also["slug"])

    for slug in sorted(by_port.keys() - by_slug.keys()):
        errors.append(f"{slug}: port has no catalog entry")
    if "dev.mtweak.tumble" in package_ids:
        errors.append("Tumble: duplicate package ID")
    own_package("dev.mtweak.tumble", "tweaks/Tumble/control", "Tumble")
    # tools/build.sh packs every tweak in tweaks/: none goes into the source without a page.
    for path in sorted((ROOT / "tweaks").glob("*/")):
        if path / "control" not in controls:
            errors.append(f"tweaks/{path.name}: built into the source, and not in the catalog")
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
