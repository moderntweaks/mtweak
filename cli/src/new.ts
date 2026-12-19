// SPDX-License-Identifier: MIT
// mtweak new: a project from a template.
import { existsSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync, chmodSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { createInterface } from "node:readline/promises";
import { fileURLToPath } from "node:url";
import { Problem } from "./project";
import { bold, cyan, dim, say } from "./run";

export const TEMPLATES: Record<string, string> = {
  reach: "One file, Xcode alone: find what is on screen and change it. No hooks.",
  hook: "One file, Xcode alone: replace a method with the Objective-C runtime.",
  app: "One file, Xcode alone: an empty tweak for an app, with the helpers a hook needs.",
  theos: "A Theos project: hooks written in Logos (needs Theos).",
};

export type Answers = { name: string; id: string; template: string; bundle: string; folder: string };

const templates = () => {
  // dist/mtweak.js and src/new.ts are both one folder below the package.
  const here = dirname(fileURLToPath(import.meta.url));
  for (const at of [join(here, "..", "templates"), join(here, "templates")]) if (existsSync(at)) return at;
  throw new Problem("This copy of mtweak has no templates folder.");
};

export function checkName(name: string): string | null {
  if (!/^[A-Za-z][A-Za-z0-9]*$/.test(name)) return "A name is letters and digits, starting with a letter (it becomes NAME.dylib and names in code).";
  return null;
}
export function checkId(id: string): string | null {
  if (!/^[a-z0-9][a-z0-9+.-]+$/.test(id) || !id.includes(".")) return "A package id is lower case, like dev.you.mytweak.";
  return null;
}
export function checkBundle(bundle: string): string | null {
  if (!/^[A-Za-z0-9][A-Za-z0-9.-]*$/.test(bundle) || !bundle.includes(".")) return "A bundle identifier looks like com.apple.springboard.";
  return null;
}

/** Writes the template into the folder, with the answers in file names and contents. */
export function write(a: Answers): string[] {
  const from = join(templates(), a.template);
  if (!existsSync(from)) throw new Problem(`No template "${a.template}". There are: ${Object.keys(TEMPLATES).join(", ")}`);
  if (existsSync(a.folder) && readdirSync(a.folder).length) throw new Problem(`${a.folder} exists and is not empty.`);
  const fill = (text: string) => text.replaceAll("__NAME__", a.name).replaceAll("__ID__", a.id).replaceAll("__BUNDLE__", a.bundle);
  const made: string[] = [];
  const copy = (at: string, to: string) => {
    mkdirSync(to, { recursive: true });
    for (const entry of readdirSync(at)) {
      const source = join(at, entry);
      // npm leaves .gitignore out of a package: the template's is named "gitignore".
      const target = join(to, fill(entry === "gitignore" ? ".gitignore" : entry));
      if (statSync(source).isDirectory()) copy(source, target);
      else {
        writeFileSync(target, fill(readFileSync(source, "utf8")));
        if (statSync(source).mode & 0o111) chmodSync(target, 0o755);
        made.push(target);
      }
    }
  };
  copy(from, a.folder);
  return made;
}

export async function create(args: string[], flags: Record<string, string>): Promise<void> {
  const ask = process.stdin.isTTY && flags.yes === undefined;
  const rl = ask ? createInterface({ input: process.stdin, output: process.stdout }) : null;
  const question = async (text: string, fallback: string, check: (v: string) => string | null, given?: string) => {
    if (given !== undefined) {
      const wrong = check(given);
      if (wrong) throw new Problem(wrong);
      return given;
    }
    if (!rl) return fallback;
    for (;;) {
      const typed = (await rl.question(`${bold(text)} ${dim(`(${fallback})`)} `)).trim() || fallback;
      const wrong = check(typed);
      if (!wrong) return typed;
      say("  " + wrong);
    }
  };
  try {
    const name = await question("Name", "MyTweak", checkName, args[0]);
    const id = await question("Package id", `dev.example.${name.toLowerCase()}`, checkId, flags.id);
    if (rl && flags.template === undefined) {
      say(bold("Template"));
      for (const [key, what] of Object.entries(TEMPLATES)) say(`  ${cyan(key.padEnd(6))} ${what}`);
    }
    const template = await question("Which", "reach", (v) => (TEMPLATES[v] ? null : `One of: ${Object.keys(TEMPLATES).join(", ")}`), flags.template);
    const bundle = await question("Loads into", "com.apple.springboard", checkBundle, flags.bundle);
    const folder = resolve(flags.dir ?? name);
    write({ name, id, template, bundle, folder });
    say();
    say(`${bold(name)} is in ${folder}`);
    say();
    say(`  cd ${flags.dir ?? name}`);
    say(`  mtweak install      ${dim("build it and put it into a Carryseed device")}`);
    say(`  mtweak package      ${dim("rootless and RootHide packages in packages/")}`);
    if (template === "theos" && !process.env.THEOS) say(`\n${dim("This template needs Theos: https://mtweak.dev/docs/setup/theos/")}`);
  } finally {
    rl?.close();
  }
}
