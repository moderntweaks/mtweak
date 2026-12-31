#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Apps inside a tweak package must retain executable permissions in either scheme."""
import io
from pathlib import Path
import tempfile
import tarfile
import unittest
import mkdeb

class AppPackages(unittest.TestCase):
    def test_embedded_app_modes(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder);tweak=root/'Demo';app=tweak/'files/Applications/Demo.app';app.mkdir(parents=True)
            (tweak/'control').write_text('Package: dev.example.demo\nVersion: 1.0\nArchitecture: iphoneos-arm64\n')
            (app/'Demo').write_bytes(b'own test executable');(app/'Demo').chmod(0o755)
            (app/'Info.plist').write_bytes(b'own test metadata');(app/'Info.plist').chmod(0o644)
            for scheme,prefix in [('rootless','var/jb/'),('roothide','')]:
                package=mkdeb.build(tweak,root/'out',scheme).read_bytes()
                # ar member headers are fixed at 60 bytes; follow lengths and padding.
                at=8;members={}
                while at<len(package):
                    name=package[at:at+16].decode().strip();size=int(package[at+48:at+58]);at+=60
                    members[name]=package[at:at+size];at+=size+(size%2)
                with tarfile.open(fileobj=io.BytesIO(members['data.tar.gz'])) as archive:
                    base='./'+prefix+'Applications/Demo.app/'
                    self.assertEqual(archive.getmember(base+'Demo').mode,0o755)
                    self.assertEqual(archive.getmember(base+'Info.plist').mode,0o644)

if __name__=='__main__':unittest.main()
