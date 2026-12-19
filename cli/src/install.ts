// SPDX-License-Identifier: MIT
// mtweak install: build, hand the tweak to a Carryseed device, and say how it went.
import { copyFileSync } from "node:fs";
import { join } from "node:path";
import { alive } from "./agent";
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

const pause = (ms: number) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
const json = (text: string): Record<string, any> => {
  try {
    return JSON.parse(text);
  } catch {
    return {};
  }
};

/** Opens the app again and says whether the tweak is in it: 0 loaded, 1 not. The page the app
 *  was on is gone; whoever installs goes back to it. */
function reopen(tool: string, name: string, bundle: string, device: string[]): number {
  // The app that was ended may still be going: an open that meets it is lost, so it is asked again.
  pause(800);
  let loaded = false, front = "";
  for (let i = 0; i < 20 && !loaded; i++) {
    if (i % 6 === 0 && front !== bundle) run(tool, ["open", `bundle=${bundle}`, ...device]);
    pause(500);
    const list = json(run(tool, ["tweak", "list", ...device]).out);
    const mine = ((list.tweaks ?? []) as { name: string; loadedIn?: string[] }[]).find((t) => t.name === name);
    front = String(json(run(tool, ["screen", "image=false", ...device]).out).app ?? "");
    // (The tweak is listed for the programs it is in; an app in front with it listed took it.)
    loaded = !!mine?.loadedIn?.length && front === bundle;
  }
  const lines = (json(run(tool, ["log", `bundle=${bundle}`, `match=${name}`, "lines=20", ...device]).out).lines ?? []) as string[];
  // Loaded and in front is not yet working: an app that hangs (a layout that never ends) is both.
  if (loaded && alive(bundle, device[0]?.replace(/^device=/, "")) === false) {
    say(`  ${bold(bundle + ":")} ${red("hung")}  ${dim("The app is open with the tweak in it and does not answer: its main thread is busy or stuck. It is still installed: fix it and install again, or `carryseed tweak remove name=" + name + "`.")}`);
    if (lines.length) say(dim("  log:")), lines.forEach((line) => say("    " + line));
    return 1;
  }
  if (loaded) {
    say(`  ${bold(bundle + ":")} ${green("loaded")}  ${dim("The app was ended and is open again with the tweak in it: see where it is now.")}`);
  } else if (front !== bundle) {
    say(`  ${bold(bundle + ":")} ${red("crashed")}  ${dim("The app did not stay open with the tweak. It is still installed: fix it and install again, or `carryseed tweak remove name=" + name + "`.")}`);
    const last = (json(run(tool, ["log", `bundle=${bundle}`, "previous=true", "lines=15", ...device]).out).lines ?? []) as string[];
    const shown = last.length ? last : ((json(run(tool, ["log", `bundle=${bundle}`, "lines=15", ...device]).out).lines ?? []) as string[]);
    if (shown.length) say(dim("  the last lines it printed:")), shown.forEach((line) => say("    " + line));
    return 1;
  } else {
    say(`  ${bold(bundle + ":")} ${yellow("not loaded")}  ${dim("The app is open without it. Check the filter's bundle and that the library has an arm64e slice.")}`);
  }
  if (lines.length) say(dim("  log:")), lines.forEach((line) => say("    " + line));
  return loaded ? 0 : 1;
}

export function install(p: Project, options: { deb?: boolean; device?: string; log?: boolean; open?: boolean }): number {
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
  // An app the tweak goes into was ended, not opened again: open it and see that it took the tweak.
  const apps = Object.keys(reloaded).filter((bundle) => bundle !== "com.apple.springboard" && !bundle.startsWith("com.apple.UIKit") && reloaded[bundle] !== "not installed");
  let appCode = 0;
  for (const bundle of options.open === false ? [] : apps) appCode = Math.max(appCode, reopen(tool, p.config.name, bundle, device));
  const how = typeof answer.springboard === "string" ? answer.springboard : null;
  let code = 0;
  if (how) {
    const color = how === "loaded" ? green : how === "not loaded" ? yellow : red;
    say(`  ${bold("SpringBoard:")} ${color(how)}  ${dim(MEANS[how] ?? "")}`);
    if (how !== "loaded") code = 1;
  } else if (!Object.keys(reloaded).length) {
    say(dim("  Nothing was restarted: open the app again to load the tweak."));
  }
  // A restarted SpringBoard comes up locked: swipe up from the bottom edge, which at the Home
  // Screen does nothing.
  if (how === "loaded") {
    pause(1500);
    const screen = json(run(tool, ["screen", "image=false", ...device]).out);
    const w = Number(screen.width), h = Number(screen.height);
    if (w > 0 && h > 0) run(tool, ["swipe", `x=${Math.round(w / 2)}`, `y=${h - 20}`, `x1=${Math.round(w / 2)}`, `y1=${Math.round(h / 3)}`, "duration=0.2", ...device]);
    say(dim("  SpringBoard starts locked: it was swiped open. If the Lock Screen is still there, swipe up again (carryseed swipe)."));
  }
  if (appCode) code = appCode;
  if (options.log || (code && how)) {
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
