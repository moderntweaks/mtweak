#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
import hashlib
import io
from pathlib import Path
import runpy
import tempfile
import unittest

MODULE = runpy.run_path(str(Path(__file__).with_name('fetch-media.py')))


class MediaTests(unittest.TestCase):
    def setUp(self):
        self.row = dict(path='tweaks/demo/video.mp4', url=MODULE['PREFIX']+'demo/video.mp4',
                        size=4, sha256=hashlib.sha256(b'demo').hexdigest())

    def run_fetch(self, rows, payload):
        return MODULE['fetch'](rows, self.out, lambda *a, **k: io.BytesIO(payload))

    def test_verified_copy(self):
        with tempfile.TemporaryDirectory() as folder:
            self.out = folder
            self.run_fetch([self.row], b'demo')
            target = Path(folder)/self.row['path']
            self.assertEqual(target.read_bytes(), b'demo')
            self.assertEqual(target.stat().st_mode & 0o777, 0o644)

    def test_bad_hash_keeps_previous_file(self):
        with tempfile.TemporaryDirectory() as folder:
            self.out = folder
            target = Path(folder)/self.row['path']
            target.parent.mkdir(parents=True)
            target.write_bytes(b'previous')
            with self.assertRaises(ValueError): self.run_fetch([self.row], b'fake')
            self.assertEqual(target.read_bytes(), b'previous')
            self.assertEqual(list(target.parent.iterdir()), [target])

    def test_wrong_size(self):
        for payload in (b'abc', b'toolong'):
            with tempfile.TemporaryDirectory() as folder:
                self.out = folder
                with self.assertRaises(ValueError): self.run_fetch([self.row], payload)
                self.assertFalse((Path(folder)/self.row['path']).exists())

    def test_invalid_entries(self):
        for patch in (dict(path='../escape.mp4'), dict(path='/absolute.mp4'),
                      dict(url='http://example.com/video'), dict(sha256='bad'), dict(size=-1)):
            with self.assertRaises(ValueError): MODULE['validate']([{**self.row, **patch}])
        with self.assertRaises(ValueError): MODULE['validate']([self.row, self.row])

    def test_symlink_escape(self):
        with tempfile.TemporaryDirectory() as folder, tempfile.TemporaryDirectory() as outside:
            self.out = folder
            (Path(folder)/'tweaks').symlink_to(outside, target_is_directory=True)
            with self.assertRaises(ValueError): self.run_fetch([self.row], b'demo')


if __name__ == '__main__': unittest.main()
