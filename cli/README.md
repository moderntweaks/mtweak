# mtweak

Start, build, package and install an iOS tweak: one file or [Theos](https://theos.dev), rootless
and RootHide packages from the one build, installed into a [Carryseed](https://carryseed.com) device.

```sh
npx mtweak new MyTweak    # nothing to install; or: npm install -g mtweak

mtweak new MyTweak        # a project from a template: reach, hook or theos
cd MyTweak
mtweak install --log      # build, put it into a Carryseed device, show what it logged
mtweak package            # packages/: a rootless and a RootHide .deb
mtweak doctor             # what there is to build with and to install into
```

Documentation: <https://mtweak.dev/docs/cli/>

## Working on it

Written in TypeScript, built with [Bun](https://bun.sh) into one file that Node runs.

```sh
bun install
bun test                  # the packer, the templates, the arguments
bun run build             # dist/mtweak.js
node dist/mtweak.js help
```

`src/deb.ts` writes the packages (the same layout as `tools/mkdeb.py`), `templates/` holds what
`mtweak new` copies, with `__NAME__`, `__ID__` and `__BUNDLE__` filled in.
