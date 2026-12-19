#!/usr/bin/env node
// SPDX-License-Identifier: MIT
// mtweak: start, build, package and install an iOS tweak. https://mtweak.dev/docs/cli/
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { classes, front, inspect, setup } from "./agent";
import { build } from "./build";
import type { Scheme } from "./deb";
import { doctor } from "./doctor";
import { install } from "./install";
import { TEMPLATES, create } from "./new";
import { pack } from "./package";
import { Problem, find } from "./project";
import { skill } from "./skill";
import { bold, dim, red, say } from "./run";

const version = (() => {
  try {
    return JSON.parse(readFileSync(join(dirname(fileURLToPath(import.meta.url)), "..", "package.json"), "utf8")).version as string;
  } catch {
    return "dev";
  }
})();

const HELP = `${bold("mtweak")} ${version}: start, build, package and install an iOS tweak

  mtweak new [NAME] [--template reach|hook|app|theos] [--id dev.you.name] [--bundle com.apple.springboard | --front] [--dir FOLDER] [--yes]
      A project from a template. Asks for what you leave out.
  mtweak build
      The library, in build/NAME.dylib (arm64e and arm64, signed ad hoc).
  mtweak package [--scheme rootless|roothide]
      The .deb, in packages/: both kinds from the one library unless you name one.
  mtweak install [--deb] [--device NAME] [--log]
      Build, put it into a Carryseed device, and say how SpringBoard took it.
  mtweak doctor
      What there is to build with and to install into.

Looking into a Carryseed device (what an agent needs to write a tweak for the page in front):
  mtweak setup [--device NAME]
      Readies a device: ElleKit, and the helper that answers the two commands below.
  mtweak inspect [--text TEXT | --at X,Y | --class NAME] [--all] [--json] [--bundle ID]
      The views of the app in front: classes, positions, texts, controllers, actions.
  mtweak classes NAME [--method TEXT] [--ivars] [--json] [--bundle ID]
      A class of that app in full, or the classes whose name has the text.
  mtweak skill [install [--for claude|codex|cursor|gemini|agents] [--dir FOLDER]]
      The skill that teaches a coding agent all of this: printed, or saved for the agent.

Templates: ${Object.entries(TEMPLATES).map(([k, v]) => `\n  ${k.padEnd(6)} ${v}`).join("")}

Docs: https://mtweak.dev/docs/cli/`;

/** --key value, --key=value and --flag (value ""); the rest are positional. */
export function parse(argv: string[], booleans = ["yes", "deb", "log", "help", "version", "all", "json", "ivars", "front"]): { args: string[]; flags: Record<string, string> } {
  const args: string[] = [], flags: Record<string, string> = {};
  for (let i = 0; i < argv.length; i++) {
    const word = argv[i];
    if (!word.startsWith("--")) args.push(word);
    else if (word.includes("=")) flags[word.slice(2, word.indexOf("="))] = word.slice(word.indexOf("=") + 1);
    else if (booleans.includes(word.slice(2)) || i + 1 >= argv.length || argv[i + 1].startsWith("--")) flags[word.slice(2)] = "";
    else flags[word.slice(2)] = argv[++i];
  }
  return { args, flags };
}

async function main(argv: string[]): Promise<number> {
  const [command, ...rest] = argv;
  const { args, flags } = parse(rest);
  if (!command || command === "help" || command === "--help" || command === "-h" || flags.help !== undefined) return say(HELP), 0;
  if (command === "--version" || command === "-v" || command === "version") return say(version), 0;
  switch (command) {
    case "new":
    case "create":
      // --front: the tweak loads into the app that is in front on the device.
      if (flags.front !== undefined) flags.bundle = front(flags.device).bundle;
      await create(args, flags);
      return 0;
    case "build":
      say(dim("  " + build(find())));
      return 0;
    case "package": {
      const scheme = flags.scheme;
      if (scheme !== undefined && scheme !== "rootless" && scheme !== "roothide") throw new Problem("--scheme is rootless or roothide");
      pack(find(), scheme ? [scheme as Scheme] : ["rootless", "roothide"]);
      return 0;
    }
    case "install":
      return install(find(), { deb: flags.deb !== undefined, device: flags.device, log: flags.log !== undefined });
    case "doctor":
      return doctor();
    case "setup":
      setup(flags.device);
      return 0;
    case "inspect":
      return inspect(flags);
    case "classes":
      return classes(args, flags);
    case "skill":
      return skill(args, flags);
    default:
      throw new Problem(`No command "${command}". Try: mtweak help`);
  }
}

if (!process.env.MTWEAK_NO_MAIN) {
  // (process.exitCode, not exit(): what was printed into a pipe is written out first.)
  main(process.argv.slice(2)).then((code) => { process.exitCode = code; }, (error) => {
    if (error instanceof Problem) console.error(red("mtweak: ") + error.message);
    else console.error(error);
    process.exitCode = 1;
  });
}
