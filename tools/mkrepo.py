#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""mkrepo.py DEBS_DIR OUT_DIR: writes the package source that Sileo, Zebra and apt read:
OUT_DIR/debs/*.deb, Packages (and .gz, .bz2, .xz) and Release, a flat source whose address
is the folder itself (https://mtweak.dev/repo/). Python alone: no dpkg-scanpackages."""
import bz2
import email.utils
import gzip
import hashlib
import lzma
import os
import pathlib
import shutil
import sys
import tarfile
import io
import time

EPOCH = int(os.environ.get("SOURCE_DATE_EPOCH") or time.time())


def ar_members(data):
    """The members of an ar archive (a .deb): name -> bytes."""
    assert data[:8] == b"!<arch>\n", "not a .deb"
    at, out = 8, {}
    while at + 60 <= len(data):
        head = data[at:at + 60]
        size = int(head[48:58])
        out[head[:16].decode().strip().rstrip("/")] = data[at + 60:at + 60 + size]
        at += 60 + size + size % 2
    return out


def control_of(deb):
    members = ar_members(deb)
    name = next(n for n in members if n.startswith("control.tar"))
    with tarfile.open(fileobj=io.BytesIO(members[name])) as tar:
        return tar.extractfile(next(m for m in tar if m.name.lstrip("./") == "control")).read().decode()


def build(debs, out):
    debs, out = pathlib.Path(debs), pathlib.Path(out)
    (out / "debs").mkdir(parents=True, exist_ok=True)
    stanzas, archs = [], set()
    for deb in sorted(debs.glob("*.deb")):
        data = deb.read_bytes()
        shutil.copyfile(deb, out / "debs" / deb.name)
        control = control_of(data).strip("\n")
        archs.update(line.split(":", 1)[1].strip() for line in control.splitlines() if line.startswith("Architecture:"))
        stanzas.append(f"{control}\nFilename: debs/{deb.name}\nSize: {len(data)}\n"
                       f"MD5sum: {hashlib.md5(data).hexdigest()}\nSHA1: {hashlib.sha1(data).hexdigest()}\n"
                       f"SHA256: {hashlib.sha256(data).hexdigest()}\n")
    packages = "\n".join(stanzas).encode()
    gz = io.BytesIO()
    with gzip.GzipFile(fileobj=gz, mode="wb", mtime=EPOCH) as f:
        f.write(packages)
    files = {"Packages": packages, "Packages.gz": gz.getvalue(), "Packages.bz2": bz2.compress(packages),
             "Packages.xz": lzma.compress(packages)}
    for name, data in files.items():
        (out / name).write_bytes(data)
    release = ["Origin: Modern Tweaks", "Label: Modern Tweaks", "Suite: stable", "Version: 1.0", "Codename: ios",
               f"Architectures: {' '.join(sorted(archs))}", "Components: main",
               "Description: Tweaks for the iOS of today, built in the open from source.",
               f"Date: {email.utils.formatdate(EPOCH, usegmt=True)}"]
    for title, kind in (("MD5Sum", hashlib.md5), ("SHA256", hashlib.sha256)):
        release.append(f"{title}:")
        release += [f" {kind(data).hexdigest()} {len(data)} {name}" for name, data in files.items()]
    (out / "Release").write_text("\n".join(release) + "\n")
    return len(stanzas)


if __name__ == "__main__":
    print(build(sys.argv[1], sys.argv[2]), "packages")
