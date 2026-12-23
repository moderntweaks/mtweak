# mtweak

Start, build, package and install an iOS tweak: one file or [Theos](https://theos.dev), rootless
and RootHide packages from the one build, installed into a [Carryseed](https://carryseed.com) device.

```sh
npx mtweak new MyTweak    # nothing to install; or: npm install -g mtweak

mtweak new MyTweak        # a project from a template: reach, hook, app or theos
cd MyTweak
mtweak install --log      # build, put it into a Carryseed device, show what it logged
mtweak package            # packages/: a rootless and a RootHide .deb
mtweak doctor             # what there is to build with and to install into
```

And for changing an app that is open in the device, by hand or with a coding agent:

```sh
mtweak setup              # once a device: ElleKit and the helper that answers from inside apps
mtweak inspect            # the views of the app in front: classes, texts, owners, actions
mtweak classes Name       # a class's methods, or a search (--method WORD)
mtweak skill install      # the skill that teaches Claude Code, Codex, Cursor or Gemini CLI the round
```

Documentation: <https://mtweak.dev/docs/cli/>, and [tweaks with a coding agent](https://mtweak.dev/docs/agent/).

## Working on it

Written in TypeScript, built with [Bun](https://bun.sh) into one file that Node runs.

```sh
bun install
bun test                  # the packer, the templates, the arguments
bun run typecheck         # check the TypeScript sources
bun run build             # dist/mtweak.js
node dist/mtweak.js help
```

`helper/` is the tweak `mtweak setup` installs (`bun run build` compiles it too, which needs
Xcode) and `skill/` what `mtweak skill` prints or copies. `src/deb.ts` writes the packages (the same layout as `tools/mkdeb.py`), `templates/` holds what
`mtweak new` copies, with `__NAME__`, `__ID__` and `__BUNDLE__` filled in.
