#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Validate pinned Release links; optionally download verified media for local use."""
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import sys
import tempfile
import urllib.request

ROOT = Path(__file__).resolve().parent.parent
PREFIX = 'https://github.com/moderntweaks/mtweak/releases/download/'


def validate(rows):
    seen = set()
    for row in rows:
        path = PurePosixPath(row['path'])
        if (path.is_absolute() or '..' in path.parts or not path.parts or
                row['path'] in seen or not row['url'].startswith(PREFIX) or
                not re.fullmatch('[0-9a-f]{64}', row['sha256']) or
                not isinstance(row['size'], int) or row['size'] <= 0):
            raise ValueError('invalid or duplicate media entry')
        seen.add(row['path'])
    return rows


def fetch(rows, destination, opener=urllib.request.urlopen):
    rows = validate(rows)
    destination = Path(destination).resolve()
    for row in rows:
        target = destination / row['path']
        if not target.resolve().is_relative_to(destination):
            raise ValueError('media destination escapes build directory')
        target.parent.mkdir(parents=True, exist_ok=True)
        temporary = None
        try:
            with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as file:
                temporary = Path(file.name)
                digest = hashlib.sha256()
                size = 0
                with opener(row['url'], timeout=90) as response:
                    while block := response.read(65536):
                        size += len(block)
                        if size > row['size']:
                            raise ValueError('media exceeds pinned size')
                        digest.update(block)
                        file.write(block)
                if size != row['size'] or digest.hexdigest() != row['sha256']:
                    raise ValueError('media integrity mismatch')
            temporary.chmod(0o644)
            temporary.replace(target)
            print('media verified', row['path'])
        finally:
            if temporary and temporary.exists():
                temporary.unlink()


if __name__ == '__main__':
    rows = json.loads((ROOT / 'site/media.json').read_text())
    if sys.argv[1:] == ['--check']:
        validate(rows)
        print(f'Release media links verified: {len(rows)}; no videos copied')
    else:
        fetch(rows, Path(sys.argv[1]))
