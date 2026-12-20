<!-- SPDX-License-Identifier: MIT -->
# LoudNotes

Every label in Notes says its text in capitals: two hooks on `UILabel`, one for plain text and
one for styled text, run by run. Made with `mtweak new --template app`; the tutorial
[A tweak with the tools on the device](https://mtweak.dev/docs/tools-tutorial/) builds it step
by step, then breaks it on purpose and finds out why.

```sh
npx mtweak install --log   # build it, put it into a Carryseed device, show what it logged
npx mtweak package         # packages/: a rootless and a RootHide .deb
carryseed tweak remove name=LoudNotes   # take it out again
```
