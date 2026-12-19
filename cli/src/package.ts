// SPDX-License-Identifier: MIT
// mtweak package: packages/ID_VERSION_ARCH.deb, rootless and RootHide from the one library.
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { build } from "./build";
import { type Scheme, deb } from "./deb";
import { Problem, type Project, filter } from "./project";
import { dim, say, step, yellow } from "./run";

/** Source lines that name /var/jb: such a tweak is not the same library on RootHide. */
export function rootlessPaths(p: Project): string[] {
  const found: string[] = [];
  for (const name of readdirSync(p.root)) {
    if (!/\.(m|mm|x|xm|h|c|swift)$/.test(name)) continue;
    readFileSync(join(p.root, name), "utf8").split("\n").forEach((line, i) => {
      if (line.includes("/var/jb")) found.push(`${name}:${i + 1}`);
    });
  }
  return found;
}

export function pack(p: Project, schemes: Scheme[], options: { rebuild?: boolean } = {}): string[] {
  const { name } = p.config;
  const lib = options.rebuild === false && existsSync(join(p.root, "build", `${name}.dylib`)) ? join(p.root, "build", `${name}.dylib`) : build(p);
  for (const need of ["control", `${name}.plist`]) if (!existsSync(join(p.root, need))) throw new Problem(`No ${need} in ${p.root}`);
  const scripts: Record<string, Uint8Array> = {};
  for (const script of ["postinst", "prerm", "postrm"]) if (existsSync(join(p.root, script))) scripts[script] = readFileSync(join(p.root, script));
  const prefs = join(p.root, "Preferences.plist");
  // Files are dated by SOURCE_DATE_EPOCH when set (the same source then gives the same package), else now.
  const mtime = Number(process.env.SOURCE_DATE_EPOCH) || Math.floor(Date.now() / 1000);
  const paths = schemes.includes("roothide") ? rootlessPaths(p) : [];
  if (paths.length) {
    say(yellow("Note:") + ` the source names /var/jb (${paths.slice(0, 3).join(", ")}). On RootHide that folder has another name:`);
    say("      the RootHide package may not find those files. https://mtweak.dev/docs/background/rootless-roothide/");
  }
  mkdirSync(join(p.root, "packages"), { recursive: true });
  step(`Packing ${name}`);
  return schemes.map((scheme) => {
    const made = deb({
      name, control: readFileSync(join(p.root, "control"), "utf8"), dylib: readFileSync(lib), filter: readFileSync(filter(p)),
      preferences: existsSync(prefs) ? readFileSync(prefs) : undefined, scripts,
    }, scheme, mtime);
    const out = join(p.root, "packages", made.file);
    writeFileSync(out, made.data);
    say(`  ${scheme.padEnd(8)} ${dim("packages/")}${made.file}`);
    return out;
  });
}
