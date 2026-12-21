# Ports

Open-source tweaks by others, forked into [github.com/moderntweaks](https://github.com/moderntweaks)
and changed to work on today's iOS. Each fork's README names the original project and lists what
changed; the license is the original's. `ports.json` pins each fork to a commit:
`tools/build-ports.sh` builds those commits with [Theos](https://theos.dev/) (`THEOS`) for rootless
and with [RootHide's Theos](https://github.com/roothide/theos) (`THEOS_ROOTHIDE`) for RootHide into
`build/debs`, and they go on the source with the rest.

| Tweak | Fork | Original |
| --- | --- | --- |
| Cylinder Reborn | [moderntweaks/Cylinder-Reborn](https://github.com/moderntweaks/Cylinder-Reborn) | [ryannair05/Cylinder-Reborn](https://github.com/ryannair05/Cylinder-Reborn) (MIT) |
| Kayoko | [moderntweaks/Kayoko](https://github.com/moderntweaks/Kayoko) | [kissalexandra/Kayoko](https://github.com/kissalexandra/Kayoko) (GPL-3.0) |
| BatteryBuddy | [moderntweaks/BatteryBuddy](https://github.com/moderntweaks/BatteryBuddy) | [kissalexandra/BatteryBuddy](https://github.com/kissalexandra/BatteryBuddy) (GPL-3.0) |
| Atria | [moderntweaks/Atria](https://github.com/moderntweaks/Atria) | [ren7995/Atria](https://github.com/ren7995/Atria), via [CySxL/Atria](https://github.com/CySxL/Atria) (GPL-3.0) |

To update one: commit to its fork, then put the new commit and version in `ports.json`.
