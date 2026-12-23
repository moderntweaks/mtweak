#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Breaks a copy of the metadata in one way at a time, and expects checkmeta.py to say so."""
import json
import pathlib
import shutil
import tempfile
import unittest

import checkmeta

REPO = pathlib.Path(__file__).resolve().parent.parent
PORTS = "ports/ports.json"
CATALOG = "site/src/data/catalog.json"
DIRECTORY = "site/src/data/directory.json"
TUMBLE = "tweaks/Tumble/control"


class CheckMeta(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = pathlib.Path(temporary.name)
        files = [PORTS, CATALOG, DIRECTORY]
        files += [str(p.relative_to(REPO)) for p in REPO.glob("tweaks/*/control")]
        for name in files:
            (self.root / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(REPO / name, self.root / name)
        self.addCleanup(setattr, checkmeta, "ROOT", checkmeta.ROOT)
        checkmeta.ROOT = self.root

    def edit(self, name, change):
        value = json.loads((self.root / name).read_text())
        change(value)
        (self.root / name).write_text(json.dumps(value))

    def control(self, field, line):
        path = self.root / TUMBLE
        lines = path.read_text().splitlines()
        self.assertTrue(any(old.startswith(field + ":") for old in lines))
        path.write_text("\n".join(line if old.startswith(field + ":") else old for old in lines) + "\n")

    def expect(self, text):
        errors = checkmeta.check()
        self.assertTrue(any(text in error for error in errors), f"{text!r} not in {errors}")

    def test_repository_is_right(self):
        self.assertEqual(checkmeta.check(), [])

    def test_port_pins(self):
        whole = json.loads((self.root / PORTS).read_text())[0]["commit"]
        for commit in ("main", "v1.0", whole[:7], whole + "0"):
            with self.subTest(commit=commit):
                self.edit(PORTS, lambda ports: ports[0].update(commit=commit))
                self.expect("not to a commit in full")

    def test_port_fork(self):
        self.edit(PORTS, lambda ports: ports[0].update(fork="someone/else"))
        self.expect("not from a fork of moderntweaks")

    def test_port_version(self):
        self.edit(PORTS, lambda ports: ports[0].update(version="1.0 beta"))
        self.expect("dpkg does not take")

    def test_port_package(self):
        self.edit(PORTS, lambda ports: ports[0].update(package="x.y"))
        self.expect("package ID differs from ports.json")

    def test_missing_keys_are_named(self):
        self.edit(PORTS, lambda ports: ports[0].pop("package"))
        self.edit(CATALOG, lambda catalog: catalog[0].pop("license"))
        self.expect("has no package")
        self.expect("has no license")

    def test_directory(self):
        name = json.loads((self.root / CATALOG).read_text())[0]["name"]
        self.edit(DIRECTORY, lambda items: items.pop(next(i for i, e in enumerate(items) if e["name"] == name)))
        self.expect("missing directory entry")

    def test_tumble_version(self):
        self.control("Version", "Version: 1 0")
        self.expect("dpkg does not take")
        self.control("Version", "Version:")
        self.expect("has no Version")

    def test_tumble_package(self):
        self.control("Package", "Package: dev.mtweak.other")
        self.expect("package ID differs")

    def test_control_missing(self):
        (self.root / TUMBLE).unlink()
        self.expect("missing control file")

    def test_tweak_without_a_page(self):
        (self.root / "tweaks/New").mkdir()
        self.expect("not in the catalog")


if __name__ == "__main__":
    unittest.main()
