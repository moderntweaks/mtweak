// SPDX-License-Identifier: MIT
// A .deb written by hand: an ar archive of debian-binary, control.tar.gz and data.tar.gz.
// The same layout as tools/mkdeb.py in this repository; no dpkg on the machine that builds.
import { gzipSync } from "node:zlib";

export type Scheme = "rootless" | "roothide";
export type Entry = { path: string; data: Uint8Array; mode: number };

/** What differs between the kinds: where files go, the architecture, who runs the scripts. */
export const SCHEMES: Record<Scheme, { prefix: string; arch: string }> = {
  rootless: { prefix: "var/jb/", arch: "iphoneos-arm64" },
  roothide: { prefix: "", arch: "iphoneos-arm64e" },
};

const enc = new TextEncoder();

function header(name: string, size: number, mode: number, type: "0" | "5", mtime: number): Uint8Array {
  if (enc.encode(name).length > 100) throw new Error(`path too long for a package: ${name}`);
  const block = new Uint8Array(512);
  const put = (text: string, at: number) => block.set(enc.encode(text), at);
  const octal = (n: number, width: number) => n.toString(8).padStart(width - 1, "0") + "\0";
  put(name, 0);
  put(octal(mode, 8), 100);
  put(octal(0, 8), 108);
  put(octal(0, 8), 116);
  put(octal(size, 12), 124);
  put(octal(mtime, 12), 136);
  put("        ", 148);
  put(type, 156);
  put("ustar\0" + "00", 257);
  put("root", 265);
  put("root", 297);
  let sum = 0;
  for (const byte of block) sum += byte;
  put(sum.toString(8).padStart(6, "0") + "\0 ", 148);
  return block;
}

/** A tar of the entries, with the folders above each file, all owned by root. */
export function tar(entries: Entry[], mtime: number): Uint8Array {
  const parts: Uint8Array[] = [];
  const seen = new Set<string>();
  for (const { path, data, mode } of entries) {
    const names = path.replace(/^\/+|\/+$/g, "").split("/");
    for (let i = 1; i < names.length; i++) {
      const folder = "./" + names.slice(0, i).join("/") + "/";
      if (seen.has(folder)) continue;
      seen.add(folder);
      parts.push(header(folder, 0, 0o755, "5", mtime));
    }
    parts.push(header("./" + names.join("/"), data.length, mode, "0", mtime), data);
    const rest = data.length % 512;
    if (rest) parts.push(new Uint8Array(512 - rest));
  }
  parts.push(new Uint8Array(1024));
  return concat(parts);
}

export function concat(parts: Uint8Array[]): Uint8Array {
  const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
  let at = 0;
  for (const part of parts) {
    out.set(part, at);
    at += part.length;
  }
  return out;
}

export function ar(members: [string, Uint8Array][], mtime: number): Uint8Array {
  const parts: Uint8Array[] = [enc.encode("!<arch>\n")];
  for (const [name, data] of members) {
    const head = name.padEnd(16) + String(mtime).padEnd(12) + "0".padEnd(6) + "0".padEnd(6) + "100644".padEnd(8) + String(data.length).padEnd(10) + "`\n";
    parts.push(enc.encode(head), data);
    if (data.length % 2) parts.push(enc.encode("\n"));
  }
  return concat(parts);
}

/** A control file's fields in order; continuation lines stay with their field. */
export function fields(control: string): Record<string, string> {
  const out: Record<string, string> = {};
  let key = "";
  for (const line of control.split("\n")) {
    if (/^[ \t]/.test(line) && key) out[key] += "\n" + line;
    else if (line.includes(":")) {
      key = line.slice(0, line.indexOf(":"));
      out[key] = line.slice(line.indexOf(":") + 1).trim();
    }
  }
  return out;
}

export type Tweak = {
  name: string;
  control: string;
  dylib: Uint8Array;
  filter: Uint8Array;
  /** PreferenceLoader's page, if the tweak has one. */
  preferences?: Uint8Array;
  /** postinst, prerm, postrm as written for rootless (#!/var/jb/bin/sh). */
  scripts?: Record<string, Uint8Array>;
};

/** The package of a built tweak for one kind. The library is the same in both. */
export function deb(tweak: Tweak, scheme: Scheme, mtime: number): { file: string; data: Uint8Array } {
  const { prefix, arch } = SCHEMES[scheme];
  const folder = `${prefix}Library/MobileSubstrate/DynamicLibraries/`;
  const data: Entry[] = [
    { path: `${folder}${tweak.name}.dylib`, data: tweak.dylib, mode: 0o755 },
    { path: `${folder}${tweak.name}.plist`, data: tweak.filter, mode: 0o644 },
  ];
  if (tweak.preferences) data.push({ path: `${prefix}Library/PreferenceLoader/Preferences/${tweak.name}.plist`, data: tweak.preferences, mode: 0o644 });
  const size = Math.floor(data.reduce((n, e) => n + e.data.length, 0) / 1024) + 1;
  const lines = tweak.control.replace(/\n+$/, "").split("\n")
    .filter((line) => !line.startsWith("Installed-Size:"))
    .map((line) => (line.startsWith("Architecture:") ? `Architecture: ${arch}` : line));
  if (!lines.some((line) => line.startsWith("Architecture:"))) lines.push(`Architecture: ${arch}`);
  const control = lines.join("\n") + `\nInstalled-Size: ${size}\n`;
  const info = fields(control);
  for (const need of ["Package", "Version"]) if (!info[need]) throw new Error(`control has no ${need} field`);
  const meta: Entry[] = [{ path: "control", data: enc.encode(control), mode: 0o644 }];
  for (const [name, script] of Object.entries(tweak.scripts ?? {})) {
    const text = new TextDecoder().decode(script).replace(/^#!\/var\/jb\//, "#!/" + prefix);
    meta.push({ path: name, data: enc.encode(text), mode: 0o755 });
  }
  const gz = (bytes: Uint8Array) => new Uint8Array(gzipSync(bytes, { level: 9 }));
  return {
    file: `${info.Package}_${info.Version}_${arch}.deb`,
    data: ar([["debian-binary", enc.encode("2.0\n")], ["control.tar.gz", gz(tar(meta, mtime))], ["data.tar.gz", gz(tar(data, mtime))]], mtime),
  };
}
