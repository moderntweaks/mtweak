// SPDX-License-Identifier: MIT
// A project: the folder with mtweak.json, and what the commands need from it.
import { existsSync, readFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";

export type Config = {
  /** The tweak's name: NAME.dylib, NAME.plist. */
  name: string;
  /** "clang": sources compiled by this tool with Xcode's SDK. "theos": `make` builds it. */
  build: "clang" | "theos";
  sources?: string[];
  frameworks?: string[];
  /** The oldest iOS it runs on. */
  minimum?: string;
};

export type Project = { root: string; config: Config };

export class Problem extends Error {}

/** The project the current folder is in (looks upward for mtweak.json). */
export function find(from = process.cwd()): Project {
  let at = resolve(from);
  for (;;) {
    const file = join(at, "mtweak.json");
    if (existsSync(file)) {
      let config: Config;
      try {
        config = JSON.parse(readFileSync(file, "utf8"));
      } catch (error) {
        throw new Problem(`${file} is not valid JSON: ${(error as Error).message}`);
      }
      if (!config.name || !/^[A-Za-z][A-Za-z0-9_-]*$/.test(config.name)) throw new Problem(`${file}: "name" is missing or not a plain name`);
      if (config.build !== "clang" && config.build !== "theos") throw new Problem(`${file}: "build" must be "clang" or "theos"`);
      return { root: at, config };
    }
    const up = dirname(at);
    if (up === at) throw new Problem("No mtweak.json here or above. Start a project with: mtweak new");
    at = up;
  }
}

export const built = (p: Project) => join(p.root, "build", `${p.config.name}.dylib`);
export const filter = (p: Project) => join(p.root, `${p.config.name}.plist`);
