#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""mkdeb.py TWEAK_DIR OUT_DIR: packs a built tweak into a .deb for rootless jailbreaks
(everything under /var/jb), with Python alone: no dpkg on the machine that builds.
Files are dated SOURCE_DATE_EPOCH if that is set (the source's last commit, in CI, so the same
source gives the same package) and now otherwise: a package manager, and Carryseed, tell a
changed tweak by its files' dates.

A tweak's folder holds: control (the package's fields), NAME.dylib (built by its build.sh),
NAME.plist (the filter: which programs it goes into) and, if it has them, Preferences.plist
(PreferenceLoader's page) and the scripts dpkg runs (postinst, prerm, postrm). Prints the
.deb's path."""
import gzip
import io
import os
import pathlib
import sys
import tarfile
import time

EPOCH = int(os.environ.get("SOURCE_DATE_EPOCH") or time.time())


def fields(text):
    """A control file's fields, in order (continuation lines kept with their field)."""
    out, key = {}, None
    for line in text.splitlines():
        if line[:1] in " \t" and key:
            out[key] += "\n" + line
        elif ":" in line:
            key, value = line.split(":", 1)
            out[key] = value.strip()
    return out


def tar_gz(entries):
    """entries: (path, bytes or None for a folder, mode). A gzip'd tar owned by root."""
    raw = io.BytesIO()
    with tarfile.open(fileobj=raw, mode="w", format=tarfile.GNU_FORMAT) as tar:
        seen = set()
        for path, data, mode in entries:
            parts = path.strip("/").split("/")
            folders = parts if data is None else parts[:-1]
            for i in range(1, len(folders) + 1):
                folder = "./" + "/".join(folders[:i])
                if folder in seen:
                    continue
                seen.add(folder)
                info = tarfile.TarInfo(folder)
                info.type, info.mode, info.mtime = tarfile.DIRTYPE, 0o755, EPOCH
                info.uname = info.gname = "root"
                tar.addfile(info)
            if data is None:
                continue
            info = tarfile.TarInfo("./" + "/".join(parts))
            info.size, info.mode, info.mtime = len(data), mode, EPOCH
            info.uname = info.gname = "root"
            tar.addfile(info, io.BytesIO(data))
    out = io.BytesIO()
    with gzip.GzipFile(fileobj=out, mode="wb", mtime=EPOCH) as gz:
        gz.write(raw.getvalue())
    return out.getvalue()


def ar(members):
    out = b"!<arch>\n"
    for name, data in members:
        out += f"{name:<16}{EPOCH:<12}{0:<6}{0:<6}{'100644':<8}{len(data):<10}`\n".encode()
        out += data + (b"\n" if len(data) % 2 else b"")
    return out


def build(tweak, out_dir):
    tweak, out_dir = pathlib.Path(tweak), pathlib.Path(out_dir)
    name = tweak.name
    control = (tweak / "control").read_text()
    info = fields(control)
    data = [(f"var/jb/Library/MobileSubstrate/DynamicLibraries/{name}.dylib", (tweak / f"{name}.dylib").read_bytes(), 0o755),
            (f"var/jb/Library/MobileSubstrate/DynamicLibraries/{name}.plist", (tweak / f"{name}.plist").read_bytes(), 0o644)]
    prefs = tweak / "Preferences.plist"
    if prefs.exists():
        data.append((f"var/jb/Library/PreferenceLoader/Preferences/{name}.plist", prefs.read_bytes(), 0o644))
    size = sum(len(d) for _, d, _ in data) // 1024 + 1
    control = control.rstrip("\n") + f"\nInstalled-Size: {size}\n"
    scripts = [(name, (tweak / name).read_bytes(), 0o755) for name in ("postinst", "prerm", "postrm") if (tweak / name).exists()]
    deb = ar([("debian-binary", b"2.0\n"),
              ("control.tar.gz", tar_gz([("control", control.encode(), 0o644)] + scripts)),
              ("data.tar.gz", tar_gz(data))])
    out_dir.mkdir(parents=True, exist_ok=True)
    out = out_dir / f"{info['Package']}_{info['Version']}_{info['Architecture']}.deb"
    out.write_bytes(deb)
    return out


if __name__ == "__main__":
    print(build(sys.argv[1], sys.argv[2]))
