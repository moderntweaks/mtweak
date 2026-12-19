// SPDX-License-Identifier: MIT
// mtweak skill: the skill that teaches a coding agent to make a tweak for the page the user has open, printed
// or saved where the agent finds its skills.
import { cpSync, existsSync, mkdirSync, readFileSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { Problem } from "./project";
import { bold, dim, say } from "./run";

const AGENTS: Record<string, string> = { claude: ".claude", codex: ".codex", cursor: ".cursor", gemini: ".gemini", agents: ".agents" };

export function skillFolder(): string {
  const here = dirname(fileURLToPath(import.meta.url));
  for (const at of [join(here, "..", "skill"), join(here, "skill")]) if (existsSync(join(at, "SKILL.md"))) return at;
  throw new Problem("This copy of mtweak has no skill folder.");
}

/** Where the skill goes: --dir, else for the named agent, else for each agent this Mac has. */
export function targets(flags: Record<string, string>, home = homedir()): string[] {
  if (flags.dir !== undefined) return [resolve(flags.dir)];
  if (flags.for !== undefined) {
    const folder = AGENTS[flags.for];
    if (!folder) throw new Problem(`--for is one of: ${Object.keys(AGENTS).join(", ")}`);
    return [join(home, folder, "skills")];
  }
  const have = Object.values(AGENTS).filter((folder) => existsSync(join(home, folder))).map((folder) => join(home, folder, "skills"));
  return have.length ? have : [join(home, ".agents", "skills")];
}

export function skill(args: string[], flags: Record<string, string>): number {
  const from = skillFolder();
  if (args[0] !== "install") return say(readFileSync(join(from, "SKILL.md"), "utf8").trimEnd()), 0;
  for (const folder of targets(flags)) {
    const to = join(folder, "mtweak");
    mkdirSync(folder, { recursive: true });
    cpSync(from, to, { recursive: true });
    say(`  ${bold("saved")}  ${to}`);
  }
  say(dim("\nOpen the app's page in Carryseed, then tell your agent what to change there."));
  return 0;
}
