// SPDX-License-Identifier: MIT
// Running other programs, and saying things.
import { spawnSync } from "node:child_process";
import { existsSync } from "node:fs";

const tty = process.stdout.isTTY && !process.env.NO_COLOR;
const paint = (code: number) => (text: string) => (tty ? `\x1b[${code}m${text}\x1b[0m` : text);
export const bold = paint(1), dim = paint(2), red = paint(31), green = paint(32), yellow = paint(33), cyan = paint(36);

export const say = (text = "") => console.log(text);
export const step = (text: string) => console.log(cyan("==>") + " " + bold(text));

export type Ran = { code: number; out: string; err: string };

/** Runs a program and gives what it printed. `show` lets it print as it goes. */
export function run(program: string, args: string[], options: { cwd?: string; show?: boolean; env?: NodeJS.ProcessEnv } = {}): Ran {
  const done = spawnSync(program, args, {
    cwd: options.cwd, env: options.env ?? process.env, encoding: "utf8", maxBuffer: 64 * 1024 * 1024,
    stdio: options.show ? ["ignore", "inherit", "inherit"] : ["ignore", "pipe", "pipe"],
  });
  if (done.error) return { code: 127, out: "", err: (done.error as Error).message };
  return { code: done.status ?? 1, out: done.stdout ?? "", err: done.stderr ?? "" };
}

/** Where the carryseed command is: $CARRYSEED, the PATH, or inside the app. */
export function carryseed(): string | null {
  const named = process.env.CARRYSEED;
  if (named) return named;
  if (run("/usr/bin/which", ["carryseed"]).code === 0) return "carryseed";
  const inApp = "/Applications/Carryseed.app/Contents/MacOS/carryseed";
  return existsSync(inApp) ? inApp : null;
}
