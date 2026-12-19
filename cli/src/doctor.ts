// SPDX-License-Identifier: MIT
// mtweak doctor: what is there to build with and to install into.
import { existsSync } from "node:fs";
import { join } from "node:path";
import { carryseed, dim, green, red, run, say, yellow } from "./run";

type Check = { what: string; state: "ok" | "missing" | "optional"; note: string };

export function checks(): Check[] {
  const out: Check[] = [];
  const sdk = run("xcrun", ["--sdk", "iphoneos", "--show-sdk-version"]);
  out.push(sdk.code === 0
    ? { what: "Xcode's iOS SDK", state: "ok", note: sdk.out.trim() }
    : { what: "Xcode's iOS SDK", state: "missing", note: "Install Xcode, open it once, then: sudo xcode-select -s /Applications/Xcode.app" });
  const sign = run("/usr/bin/which", ["codesign"]);
  out.push({ what: "codesign", state: sign.code === 0 ? "ok" : "missing", note: sign.code === 0 ? "" : "Comes with Xcode's command line tools." });
  const theos = process.env.THEOS;
  if (theos && existsSync(join(theos, "makefiles", "common.mk"))) out.push({ what: "Theos", state: "ok", note: theos });
  else out.push({ what: "Theos", state: "optional", note: (theos ? `THEOS is ${theos}, which is not a Theos folder. ` : "THEOS is not set. ") + "Only for the theos template: https://mtweak.dev/docs/setup/theos/" });
  if (theos) {
    const ldid = run("/usr/bin/which", ["ldid"]);
    out.push({ what: "ldid", state: ldid.code === 0 ? "ok" : "optional", note: ldid.code === 0 ? "" : "Theos signs with it: brew install ldid" });
  }
  const tool = carryseed();
  if (!tool) {
    out.push({ what: "Carryseed", state: "optional", note: "Not found. For `mtweak install`: https://mtweak.dev/docs/setup/carryseed/" });
    return out;
  }
  out.push({ what: "carryseed command", state: "ok", note: tool });
  const listed = run(tool, ["tweak", "list"]);
  let state: any = null;
  try {
    state = JSON.parse(listed.out);
  } catch { /* said below */ }
  if (!state || state.error || state.ok === false) {
    out.push({ what: "A device to install into", state: "missing", note: String(state?.error ?? (listed.out + listed.err).trim().split("\n")[0] ?? "carryseed did not answer") });
    return out;
  }
  const packages = state.packages ?? {};
  if (!packages.installed) out.push({ what: "Packages on the device", state: "missing", note: "Carryseed > Settings > Packages > Rootless, with Tweaks on, then restart iOS." });
  else if (packages.scheme === "roothide") out.push({ what: "Packages on the device", state: "optional", note: "RootHide: only packages install (`mtweak install --deb` does not fit either: it makes a rootless one). Develop on a rootless device." });
  else out.push({ what: "Packages on the device", state: "ok", note: "rootless" });
  if (packages.safeMode) out.push({ what: "Safe mode", state: "missing", note: `SpringBoard runs without tweaks (${packages.safeMode}).` });
  const tweaks = (state.tweaks ?? []) as { name: string }[];
  out.push({ what: "Tweaks on the device", state: "ok", note: tweaks.length ? tweaks.map((t) => t.name).join(", ") : "none" });
  return out;
}

export function doctor(): number {
  let bad = 0;
  for (const check of checks()) {
    const mark = check.state === "ok" ? green("ok     ") : check.state === "missing" ? red("missing") : yellow("—      ");
    if (check.state === "missing") bad++;
    say(`${mark} ${check.what}${check.note ? dim("  " + check.note) : ""}`);
  }
  return bad ? 1 : 0;
}
