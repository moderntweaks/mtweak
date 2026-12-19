// SPDX-License-Identifier: MIT
// mtweak build: the tweak's library in build/NAME.dylib, signed ad hoc, arm64e and arm64.
import { copyFileSync, existsSync, mkdirSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";
import { Problem, type Project, built } from "./project";
import { run, step } from "./run";

function newest(folder: string, name: string): string | null {
  let best: string | null = null, when = 0;
  const walk = (at: string) => {
    for (const entry of readdirSync(at, { withFileTypes: true })) {
      const path = join(at, entry.name);
      if (entry.isDirectory()) walk(path);
      else if (entry.name === name && statSync(path).mtimeMs > when) [best, when] = [path, statSync(path).mtimeMs];
    }
  };
  if (existsSync(folder)) walk(folder);
  return best;
}

export function build(p: Project): string {
  const { name } = p.config;
  const out = built(p);
  mkdirSync(join(p.root, "build"), { recursive: true });
  if (p.config.build === "theos") {
    if (!process.env.THEOS) throw new Problem("This is a Theos project and THEOS is not set. See https://mtweak.dev/docs/setup/theos/ (mtweak doctor checks it).");
    step(`Building ${name} with Theos`);
    // The library is the same for both kinds of package; mtweak package packs it twice.
    const made = run("make", ["THEOS_PACKAGE_SCHEME=rootless", "FINALPACKAGE=1"], { cwd: p.root, show: true });
    if (made.code !== 0) throw new Problem("make failed (its messages are above).");
    const lib = newest(join(p.root, ".theos", "obj"), `${name}.dylib`);
    if (!lib) throw new Problem(`make finished but there is no ${name}.dylib under .theos/obj. Is TWEAK_NAME in the Makefile "${name}"?`);
    copyFileSync(lib, out);
    return out;
  }
  const sdk = run("xcrun", ["--sdk", "iphoneos", "--show-sdk-path"]);
  if (sdk.code !== 0) throw new Problem("Xcode's iOS SDK was not found (xcrun --sdk iphoneos). Install Xcode and open it once; mtweak doctor says more.");
  const sources = p.config.sources ?? [`${name}.m`];
  for (const source of sources) if (!existsSync(join(p.root, source))) throw new Problem(`No ${source} in ${p.root}`);
  const frameworks = p.config.frameworks ?? ["Foundation", "UIKit"];
  step(`Building ${name} (${sources.join(", ")})`);
  const made = run("xcrun", ["--sdk", "iphoneos", "clang", "-arch", "arm64e", "-arch", "arm64",
    `-miphoneos-version-min=${p.config.minimum ?? "15.0"}`, "-dynamiclib", "-fobjc-arc", "-O2",
    ...frameworks.flatMap((f) => ["-framework", f]), "-o", out, ...sources], { cwd: p.root, show: true });
  if (made.code !== 0) throw new Problem("The compiler stopped (its messages are above).");
  const signed = run("codesign", ["-f", "-s", "-", out]);
  if (signed.code !== 0) throw new Problem(`codesign failed: ${signed.err.trim()}`);
  return out;
}
