// SPDX-License-Identifier: MIT
// mtweak install: build, hand the tweak to a Carryseed device, and say how it went.
import { copyFileSync } from "node:fs";
import { join } from "node:path";
import { build } from "./build";
import { pack } from "./package";
import { Problem, type Project, filter } from "./project";
import { bold, carryseed, dim, green, red, run, say, step, yellow } from "./run";

const MEANS: Record<string, string> = {
  loaded: "SpringBoard is up with the tweak in it.",
  "not loaded": "SpringBoard is up without it. Check the filter's bundle and that the library has an arm64e slice.",
  crashed: "SpringBoard ended with it twice. The tweak was taken out again; `carryseed log previous=true` has the reason.",
  hung: "SpringBoard never came up. The tweak was taken out again; look at what the constructor waits for.",
  "not restarted": "No SpringBoard came back. iOS restarts itself when SpringBoard crashes three times in about a minute: start the device again.",
};

export function install(p: Project, options: { deb?: boolean; device?: string; log?: boolean }): number {
  const tool = carryseed();
  if (!tool) {
    throw new Problem("The carryseed command was not found. mtweak installs into a Carryseed device: https://mtweak.dev/docs/setup/carryseed/\n" +
      "On a jailbroken device, install the package from `mtweak package` yourself (https://mtweak.dev/docs/setup/device/).");
  }
  let file: string;
  if (options.deb) file = pack(p, ["rootless"])[0];
  else {
    file = build(p);
    // The filter goes beside the library: that is where `carryseed tweak install` looks for it.
    copyFileSync(filter(p), join(p.root, "build", `${p.config.name}.plist`));
  }
  step(`Installing ${p.config.name} with ${tool === "carryseed" ? "carryseed" : dim(tool)}`);
  const device = options.device ? [`device=${options.device}`] : [];
  const done = run(tool, ["tweak", "install", `file=${file}`, ...device]);
  let answer: Record<string, unknown> = {};
  try {
    answer = JSON.parse(done.out);
  } catch {
    throw new Problem(`carryseed did not answer as expected:\n${(done.out + done.err).trim() || "(nothing)"}`);
  }
  if (answer.error || answer.ok === false) throw new Problem(`carryseed: ${answer.error ?? "refused"}`);
  if (typeof answer.code === "number" && answer.code !== 0) throw new Problem(`The package was not installed:\n${String(answer.output ?? "").trim()}`);
  const reloaded = (answer.reloaded ?? {}) as Record<string, string>;
  for (const [bundle, what] of Object.entries(reloaded)) say(`  ${bundle}: ${what}`);
  const how = typeof answer.springboard === "string" ? answer.springboard : null;
  let code = 0;
  if (how) {
    const color = how === "loaded" ? green : how === "not loaded" ? yellow : red;
    say(`  ${bold("SpringBoard:")} ${color(how)}  ${dim(MEANS[how] ?? "")}`);
    if (how !== "loaded") code = 1;
  } else if (!Object.keys(reloaded).length) {
    say(dim("  Nothing was restarted: open the app again to load the tweak."));
  }
  if (options.log || code) {
    // After a crash or a hang the reason is in what the ended SpringBoard printed last, whoever printed it.
    const ended = how === "crashed" || how === "hung";
    const log = run(tool, ["log", ...(ended ? ["previous=true", "lines=15"] : [`match=${p.config.name}`, "lines=20"]), ...device]);
    try {
      const lines = (JSON.parse(log.out).lines ?? []) as string[];
      if (lines.length) say(dim(ended ? "  the last lines before it ended:" : "  log:")), lines.forEach((line) => say("    " + line));
    } catch { /* the log is a convenience */ }
  }
  return code;
}
