// SPDX-License-Identifier: MIT
// mtweak setup, inspect, classes: what is on the screen of a Carryseed device, and what the
// classes behind it can do. The answers come from MTweakAgent (helper/), a tweak this command
// puts into the device: a request is a file pushed into the device, the answer a file pulled back.
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { Problem } from "./project";
import { bold, carryseed, cyan, dim, run, say, step, yellow } from "./run";

const FOLDER = "/var/tmp/mtweak-agent";
const HELPER = "MTweakAgent";
const SPRINGBOARD = "com.apple.springboard";

type Json = Record<string, any>;

function tool(): string {
  const found = carryseed();
  if (!found) throw new Problem("The carryseed command was not found. These commands look into a Carryseed device: https://mtweak.dev/docs/setup/carryseed/");
  return found;
}

/** One carryseed request; its JSON answer, or a Problem with what it said. */
function ask(args: string[], device?: string): Json {
  const done = run(tool(), [...args, ...(device ? [`device=${device}`] : [])]);
  let answer: Json;
  try {
    answer = JSON.parse(done.out);
  } catch {
    throw new Problem(`carryseed did not answer as expected:\n${(done.out + done.err).trim() || "(nothing)"}`);
  }
  if (answer.error || answer.ok === false) throw new Problem(`carryseed: ${answer.error ?? "refused"}`);
  return answer;
}

function helperFiles(): { dylib: string; filter: string } {
  const here = dirname(fileURLToPath(import.meta.url));
  for (const at of [join(here, "helper"), join(here, "..", "dist", "helper"), join(here, "..", "helper", "build")]) {
    const dylib = join(at, `${HELPER}.dylib`);
    const filter = existsSync(join(at, `${HELPER}.plist`)) ? join(at, `${HELPER}.plist`) : join(at, "..", `${HELPER}.plist`);
    if (existsSync(dylib) && existsSync(filter)) return { dylib, filter };
  }
  throw new Problem("This copy of mtweak has no helper (dist/helper). Build it with: bun run build");
}

export type Front = { bundle: string; shown: string; width: number; height: number; texts: { text: string; x: number; y: number; w: number; h: number }[] };

/** The app in front and the size of the screen, as carryseed sees it. */
export function front(device?: string): Front {
  const screen = ask(["screen", "image=false"], device);
  const app = String(screen.app ?? "");
  return { bundle: app || SPRINGBOARD, shown: app || "the Home Screen (SpringBoard)", width: Number(screen.width), height: Number(screen.height), texts: screen.texts ?? [] };
}

function installed(device?: string): boolean {
  const list = ask(["tweak", "list"], device);
  return ((list.tweaks ?? []) as { name: string }[]).some((t) => t.name === HELPER);
}

/** Readies a device: ElleKit (carryseed tweak setup) and the helper. */
export function setup(device?: string, options: { quiet?: boolean } = {}): void {
  const list = ask(["tweak", "list"], device);
  const packages = list.packages ?? {};
  if (!packages.installed) throw new Problem("The device has no packages: Carryseed > Settings > Packages > Rootless, with Tweaks on, then restart iOS.");
  if (packages.scheme === "roothide") throw new Problem("This device has RootHide packages. inspect and classes need a rootless device (loose tweaks go there).");
  if (!packages.tweaks) {
    step("Readying the device for tweaks (ElleKit)");
    ask(["tweak", "setup"], device);
  }
  const { dylib, filter } = helperFiles();
  step("Putting the helper into the device");
  const answer = ask(["tweak", "install", `file=${dylib}`, `filter=${filter}`, `name=${HELPER}`], device);
  if (answer.springboard && answer.springboard !== "loaded") throw new Problem(`SpringBoard did not take the helper (${answer.springboard}).`);
  ask(["exec", `sh=mkdir -p ${FOLDER} && chmod 777 ${FOLDER} && rm -f ${FOLDER}/reply-*.json`], device);
  if (!options.quiet) {
    say(`  ${bold("ready")}  ${dim("SpringBoard has it now. An app has it from its next start:")}`);
    say(dim("         carryseed kill bundle=BUNDLE, then carryseed open bundle=BUNDLE"));
  }
}

/** Whether the app's main thread answers: the helper in it, asked for nothing. null: no helper there to ask. */
export function alive(bundle: string, device?: string): boolean | null {
  try {
    if (!installed(device)) return null;
    // (A page that hangs does so once it is drawn: give it the time to be.)
    Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 1500);
    request("ping", bundle, {}, device, 5000);
    return true;
  } catch {
    return false;
  }
}

/** Asks the helper inside `bundle`. */
export function request(op: string, bundle: string, more: Json, device?: string, wait = 6000): Json {
  if (!installed(device)) setup(device, { quiet: true });
  const id = `${Date.now().toString(36)}${Math.floor(Math.random() * 1e6).toString(36)}`;
  const scratch = mkdtempSync(join(tmpdir(), "mtweak-"));
  try {
    const file = join(scratch, "request.json");
    writeFileSync(file, JSON.stringify({ id, op, bundle, ...more }));
    ask(["exec", `sh=mkdir -p ${FOLDER} && chmod 777 ${FOLDER}`], device);
    ask(["push", `file=${file}`, `path=${FOLDER}/request.json`, "mode=644"], device);
    const reply = join(scratch, "reply.json");
    const pulled = (): boolean => {
      const got = run(tool(), ["pull", `path=${FOLDER}/reply-${id}.json`, `file=${reply}`, ...(device ? [`device=${device}`] : [])]);
      return got.code === 0 && existsSync(reply);
    };
    const until = Date.now() + wait;
    let have = false;
    while (!(have = pulled()) && Date.now() < until) Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 300);
    if (!have) {
      throw new Problem(`${bundle} did not answer. An app takes the helper when it starts: if it was open before \`mtweak setup\`, open it again\n` +
        `  carryseed kill bundle=${bundle}\n  carryseed open bundle=${bundle}\nand go back to the page. An app that hangs does not answer either: if its page is blank or does not move, the last tweak\n` +
        `put into it is the first to suspect. (Apps written without UIKit, and extensions, do not answer.)`);
    }
    const answer = JSON.parse(readFileSync(reply, "utf8")) as Json;
    run(tool(), ["exec", `sh=rm -f ${FOLDER}/reply-${id}.json`, ...(device ? [`device=${device}`] : [])]);
    if (answer.error) throw new Problem(`The helper in ${bundle}: ${answer.error}`);
    return answer;
  } finally {
    rmSync(scratch, { recursive: true, force: true });
  }
}

// ---- inspect -------------------------------------------------------------------------------

type Node = Json & { class: string; frame: number[]; children?: Node[] };

/** A class of UIKit's or SwiftUI's own, by its name: not what the app wrote. */
export const system = (name: string) => /^(_?UI|_UI|UIKit\.|SwiftUI\.|_Tt[A-Za-z]*\d+(UIKit|SwiftUI)|NS|CA|_NS|PK|_PK)/.test(name);

/** The layers that draw something a view does not: backdrops, materials, glass, gradients, shapes. */
const drawn = (n: Json): string[] =>
  ((n.layers ?? []) as string[]).filter((l) => /Backdrop|Material|Glass|Gradient|Shape|Portal|^filters/.test(l));

/** UIKit's own recognizers and actions, on every view, say nothing about the app. */
const quiet = (gesture: string) => {
  const m = /^(\S+) \(action=([^,]+), target=<([^ >]+)/.exec(gesture);
  // (A scroll view's own recognizers have the app's subclass of it as their target.)
  if (/^(UIScrollView|_UI|UIText|UIVariableDelay|UITapAndAHalf)/.test(gesture)) return true;
  return m ? system(m[3]) : system(gesture);
};
const quietAction = (action: string) => system(action.replace(/^-\[/, ""));

/** "UITapGestureRecognizer (action=tapped:, target=<Foo 0x…" as "UITapGestureRecognizer -[Foo tapped:]". */
export function gesture(line: string): string {
  const m = /^(\S+) \(action=([^,]+), target=<([^ >]+)/.exec(line);
  return m ? `${m[1]} -[${m[3]} ${m[2]}]` : line.replace(/ \(action=.*$/, "");
}

/** A view that says something: a text, a name, its controller, something of the app's own. */
const interesting = (n: Node, all: boolean) =>
  all || !!(n.text || n.label || n.identifier || n.controller || n.cell || n.image || n.byLayer || drawn(n).length) || !system(n.class) ||
  ((n.actions ?? []) as string[]).some((a) => !quietAction(a)) || ((n.gestures ?? []) as string[]).some((g) => !quiet(g));

function line(n: Node, scale: number, all: boolean): string {
  const [x, y, w, h] = n.frame.map((v) => Math.round(v * scale));
  const parts = [bold(n.class)];
  if (n.kind) parts.push(dim(`(${n.kind})`));
  parts.push(dim(`${x},${y} ${w}x${h}`));
  if (n.text) parts.push(cyan(JSON.stringify(n.text)));
  if (n.label) parts.push(dim("label ") + cyan(JSON.stringify(n.label)));
  if (n.identifier) parts.push(dim(`id ${n.identifier}`));
  if (n.byLayer) parts.push(cyan("by its layer only (not in subviews: find it with layer.sublayers' delegates, or hook its class)"));
  if (drawn(n).length) parts.push(dim("layers ") + cyan(drawn(n).join(" ")));
  if (n.image) parts.push(dim("image ") + cyan(n.image));
  if (n.controller) parts.push(yellow(`controller ${n.controller}`));
  if (n.alpha !== undefined) parts.push(dim(`alpha ${n.alpha}`));
  if (n.disabled) parts.push(dim("disabled"));
  for (const action of (n.actions ?? []) as string[]) if (all || !quietAction(action)) parts.push(`action ${action}`);
  for (const g of (n.gestures ?? []) as string[]) if (all || !quiet(g)) parts.push(`gesture ${gesture(g)}`);
  return parts.join("  ");
}

/** Whether the view or one below it says something. */
function kept(n: Node, all: boolean, memo: Map<Node, boolean>): boolean {
  let known = memo.get(n);
  if (known === undefined) {
    known = interesting(n, all) || (n.children ?? []).some((c) => kept(c, all, memo));
    memo.set(n, known);
  }
  return known;
}

/** The tree as lines: the views that say something, and those that hold more than one of them.
 *  The views folded away on the way down are counted ("…3"). */
function print(n: Node, scale: number, all: boolean, depth: number, out: string[], limit: number, memo = new Map<Node, boolean>(), skipped = 0): void {
  if (out.length >= limit || !kept(n, all, memo)) return;
  const children = (n.children ?? []).filter((c) => kept(c, all, memo));
  if (!interesting(n, all) && children.length === 1 && depth > 0) return print(children[0], scale, all, depth, out, limit, memo, skipped + 1);
  out.push("  ".repeat(depth) + (skipped ? dim(`…${skipped} `) : "") + line(n, scale, all));
  for (const child of children) print(child, scale, all, depth + 1, out, limit, memo);
}

function contains(n: Node, x: number, y: number): boolean {
  const [fx, fy, fw, fh] = n.frame;
  return x >= fx && y >= fy && x < fx + fw && y < fy + fh;
}

/** Every path from a window down to a view that `match` accepts (deepest matches only for points). */
function paths(root: Node, match: (n: Node) => boolean, trail: Node[] = [], out: Node[][] = []): Node[][] {
  const here = [...trail, root];
  if (match(root)) out.push(here);
  for (const child of root.children ?? []) paths(child, match, here, out);
  return out;
}

export function inspect(flags: Record<string, string>): number {
  const device = flags.device;
  const screen = front(device);
  const bundle = flags.bundle ?? screen.bundle;
  const answer = request("inspect", bundle, {}, device);
  if (flags.json !== undefined) return say(JSON.stringify(answer, null, 1)), 0;
  // The windows on the screen carryseed shows: an iPhone Duo has two screens of its own.
  const all = flags.all !== undefined;
  const windows = (answer.windows as Node[]).filter((w) => {
    const [sw, sh] = (w.screen ?? answer.screen) as number[];
    return Math.abs(sw / sh - screen.width / screen.height) < 0.03;
  });
  const shown = windows.length ? windows : (answer.windows as Node[]);
  const [sw] = ((shown[0]?.screen ?? answer.screen) as number[]);
  const scale = screen.width / sw;  // UIKit's points to the pixels carryseed taps in
  say(`${bold(bundle)}  ${dim(`${answer.views} views in ${shown.length} window${shown.length === 1 ? "" : "s"}; positions are carryseed's (${screen.width}x${screen.height}), ${scale.toFixed(2)} a point`)}`);

  let match: ((n: Node) => boolean) | null = null, what = "";
  if (flags.at !== undefined) {
    const [x, y] = flags.at.split(",").map(Number);
    if (!Number.isFinite(x) || !Number.isFinite(y)) throw new Problem("--at is X,Y in carryseed's positions, as `carryseed screen` gives them.");
    match = (n) => contains(n, x / scale, y / scale) && !(n.children ?? []).some((c) => contains(c, x / scale, y / scale));
    what = `at ${x},${y}`;
  } else if (flags.text !== undefined) {
    const want = flags.text.toLowerCase();
    match = (n) => String(n.text ?? "").toLowerCase().includes(want) || String(n.label ?? "").toLowerCase().includes(want);
    what = `with the text "${flags.text}"`;
    // A page drawn by SwiftUI has no labels to read: carryseed read the text off the screen.
    if (!shown.some((w) => paths(w, match!).length)) {
      const seen = screen.texts.find((t) => t.text.toLowerCase().includes(want));
      if (seen) {
        const x = seen.x + seen.w / 2, y = seen.y + seen.h / 2;
        say(dim(`No view holds that text (the page may be SwiftUI). carryseed sees it at ${Math.round(x)},${Math.round(y)}: the views there:`));
        match = (n) => contains(n, x / scale, y / scale) && !(n.children ?? []).some((c) => contains(c, x / scale, y / scale));
        what = `at ${Math.round(x)},${Math.round(y)}`;
      }
    }
  } else if (flags.class !== undefined) {
    // As written first ("Icon" is in SBIconView, not in _UIContextLayerHostView); any case if that finds nothing.
    const want = flags.class;
    match = (n) => n.class.includes(want) || String(n.controller ?? "").includes(want);
    if (!shown.some((w) => paths(w, match!).length)) {
      match = (n) => n.class.toLowerCase().includes(want.toLowerCase()) || String(n.controller ?? "").toLowerCase().includes(want.toLowerCase());
    }
    what = `of a class like "${flags.class}"`;
  }

  if (!match) {
    for (const w of shown) {
      const controllers = (w.controllers ?? []) as Json[];
      const names: string[] = [];
      const walk = (c: Json, depth: number) => { names.push("  ".repeat(depth) + c.class + (c.title ? dim(` "${c.title}"`) : "") + (c.presented ? dim(" (presented)") : "")); (c.children ?? []).forEach((k: Json) => walk(k, depth + 1)); };
      controllers.forEach((c) => walk(c, 0));
      say();
      say(`${cyan("window")} ${bold(w.class)}${w.key ? dim(" (key)") : ""} ${dim(`level ${w.level}`)}`);
      if (names.length) say(dim("controllers:")), names.forEach((n) => say("  " + n));
      const out: string[] = [];
      print(w, scale, all, 0, out, Number(flags.lines) || 400);
      out.forEach((l) => say(l));
      if (out.length >= (Number(flags.lines) || 400)) say(dim("  … more: narrow it with --text, --at X,Y or --class, or raise --lines"));
    }
    return 0;
  }
  // At a position many views match, one down each branch of each window: the smallest are
  // the ones meant (an icon, not the wallpaper behind it), so they come first.
  const area = (n: Node) => n.frame[2] * n.frame[3];
  let all_paths = shown.flatMap((w) => paths(w, match!));
  if (what.startsWith("at ")) all_paths = all_paths.filter((path) => area(path[path.length - 1]) > 0).sort((a, b) => area(a[a.length - 1]) - area(b[b.length - 1]));
  const most = what.startsWith("at ") ? 4 : 12;
  let found = 0;
  for (const path of all_paths) {
    if (++found > most) break;
    say();
    say(dim(`match ${found}, from the window down:`));
    // The way down is long and mostly containers: those that say nothing are folded.
    let folded = 0, depth = 0;
    path.forEach((n, i) => {
      const last = i === path.length - 1;
      if (!last && i > 0 && !interesting(n, all)) return void folded++;
      // (Everything about the view itself and the two above it; the way there is kept short.)
      say("  ".repeat(Math.min(depth++, 20)) + (folded ? dim(`…${folded} `) : "") + line(n, scale, all && i >= path.length - 3));
      folded = 0;
    });
    const leaf = path[path.length - 1];
    const below: string[] = [];
    for (const child of leaf.children ?? []) print(child, scale, all, Math.min(depth, 20), below, 40);
    below.forEach((l) => say(l));
  }
  if (!found) return say(yellow(`No view ${what}.`) + dim(" Try without a filter, or --all for the views that say nothing.")), 1;
  if (found > most) say(dim(`\n… ${all_paths.length - most} more matches${what.startsWith("at ") ? " (larger views behind these)" : ""}`));
  return 0;
}

// ---- classes -------------------------------------------------------------------------------

const PLAIN: Record<string, string> = {
  v: "void", "@": "id", "#": "Class", ":": "SEL", B: "BOOL", c: "char", C: "unsigned char", s: "short", S: "unsigned short", i: "int", I: "unsigned int",
  l: "long", L: "unsigned long", q: "long long", Q: "unsigned long long", f: "float", d: "double", D: "long double", "*": "char *", "?": "void *",
};

/** One type off the front of an Objective-C type encoding: its C spelling and the rest. */
export function type(encoding: string): [string, string] {
  let s = encoding.replace(/^[rnNoORV]+/, "");
  const c = s[0];
  if (c === undefined) return ["", ""];
  if (c === "@") {
    if (s[1] === "?") return ["id /* block */", s.slice(2).replace(/^<[^>]*>/, "")];
    const quoted = /^@"([^"]*)"/.exec(s);
    if (quoted) return [quoted[1].startsWith("<") ? `id${quoted[1]}` : `${quoted[1]} *`, s.slice(quoted[0].length)];
    return ["id", s.slice(1)];
  }
  if (c === "^") {
    const [inner, rest] = type(s.slice(1));
    return [`${inner || "void"} *`, rest];
  }
  if (c === "{" || c === "(" || c === "[") {
    const close = c === "{" ? "}" : c === "(" ? ")" : "]";
    let depth = 0, i = 0;
    for (; i < s.length; i++) {
      if (s[i] === c) depth++;
      else if (s[i] === close && --depth === 0) break;
    }
    const body = s.slice(1, i);
    const name = c === "[" ? `${body} /* array */` : (body.split("=")[0] || "struct");
    return [c === "(" ? `union ${name}` : name === "?" ? "struct" : name, s.slice(i + 1)];
  }
  if (c === "b") return ["unsigned int /* bits */", s.slice(1).replace(/^\d+/, "")];
  return [PLAIN[c] ?? c, s.slice(1)];
}

/** "- (void)setFrame:(CGRect)a" from a selector and its type encoding. */
export function signature(sign: "-" | "+", name: string, encoding: string): string {
  const types: string[] = [];
  let rest = encoding;
  while (rest.length) {
    const [t, more] = type(rest);
    if (!t && more === rest) break;
    types.push(t);
    rest = more.replace(/^\d+/, "");
  }
  const [result, , , ...args] = types;  // after the result: self and _cmd
  const pieces = name.split(":");
  if (pieces.length === 1) return `${sign} (${result || "id"})${name}`;
  return `${sign} (${result || "id"})` + pieces.slice(0, -1).map((piece, i) => `${piece}:(${args[i] ?? "id"})a${i + 1}`).join(" ");
}

function attributes(text: string): string {
  const [t] = type(text.replace(/^T/, "").split(",")[0]);
  const flags = text.split(",").slice(1);
  const notes = [flags.includes("R") ? "readonly" : "", flags.includes("C") ? "copy" : "", flags.includes("W") ? "weak" : "", flags.includes("N") ? "nonatomic" : ""].filter(Boolean);
  return `${t}${notes.length ? dim(`  (${notes.join(", ")})`) : ""}`;
}

export function classes(args: string[], flags: Record<string, string>): number {
  const device = flags.device;
  const query = args[0] ?? "";
  if (!query && flags.method === undefined) throw new Problem("mtweak classes NAME [--method TEXT]: a class by its exact name, or the classes whose name has the text; --method: classes with a method like that.");
  const bundle = flags.bundle ?? front(device).bundle;
  let answer = request("classes", bundle, { query, method: flags.method ?? "" }, device);
  // An exact class with --method: its own methods, narrowed.
  if (flags.method !== undefined && query) {
    const exact = request("classes", bundle, { query }, device);
    if (exact.class) answer = { ...exact, narrowed: flags.method };
  }
  if (flags.json !== undefined) return say(JSON.stringify(answer, null, 1)), 0;
  if (!answer.class) {
    const matches = (answer.matches ?? []) as (string | { class: string; methods: string[] })[];
    const asked = [query ? `"${query}" in its name` : "", flags.method ? `a method with "${flags.method}" in its name` : ""].filter(Boolean).join(" and ");
    say(`${bold(String(answer.total))} class${answer.total === 1 ? "" : "es"} with ${asked} in ${bundle}${matches.length < answer.total ? dim(` (the first ${matches.length})`) : ""}`);
    if (!matches.length) say(dim("The text is taken as written, any case: no patterns. A shorter piece of the name finds more."));
    const own = Number(answer.own ?? 0);
    matches.forEach((m, i) => {
      if (own && i === 0) say(dim(`the app's own (${own}):`));
      if (own && i === own) say(dim("in the frameworks it loads:"));
      say(typeof m === "string" ? "  " + m : `  ${bold(m.class)}  ${dim(m.methods.join("  "))}`);
    });
    if (!matches.length) return 1;
    say(dim("\nOne of them in full: mtweak classes NAME"));
    return 0;
  }
  const narrow = String(answer.narrowed ?? "").toLowerCase();
  const keep = (name: string) => !narrow || name.toLowerCase().includes(narrow);
  say(`${bold(answer.class)}  ${dim(`in ${answer.image || "?"}, loaded in ${bundle}`)}`);
  say(dim("  : ") + ((answer.superclasses as string[]).join(dim(" : ")) || "(a root class)"));
  if ((answer.protocols as string[]).length) say(dim("  <") + (answer.protocols as string[]).join(", ") + dim(">"));
  const props = (answer.properties as { name: string; attributes: string }[]).filter((p) => keep(p.name));
  if (props.length) say(), say(cyan("properties")), props.forEach((p) => say(`  ${p.name}  ${dim(attributes(p.attributes))}`));
  if (flags.ivars !== undefined) {
    const ivars = (answer.ivars as { name: string; type: string }[]).filter((v) => keep(v.name));
    if (ivars.length) say(), say(cyan("ivars")), ivars.forEach((v) => say(`  ${v.name}  ${dim(type(v.type)[0])}`));
  }
  // A property's type is known better than its methods' ("id"): the getter and setter take it.
  const typed = new Map<string, string>();
  for (const p of answer.properties as { name: string; attributes: string }[]) {
    const [t] = type(p.attributes.replace(/^T/, "").split(",")[0]);
    if (!t || t === "id") continue;
    typed.set(p.name, t);
    typed.set(`set${p.name[0].toUpperCase()}${p.name.slice(1)}:`, t);
  }
  for (const [title, sign, key] of [["class methods", "+", "classMethods"], ["instance methods", "-", "instanceMethods"]] as const) {
    const methods = (answer[key] as { name: string; types: string }[]).filter((m) => keep(m.name));
    if (!methods.length) continue;
    say(), say(cyan(title));
    for (const m of methods) {
      let text = signature(sign, m.name, m.types);
      const t = sign === "-" ? typed.get(m.name) : undefined;
      if (t) text = m.name.endsWith(":") ? text.replace(/:\(id\)a1$/, `:(${t})a1`) : text.replace(/^- \(id\)/, `- (${t})`);
      say("  " + text);
    }
  }
  say(dim(`\nOnly what ${answer.class} itself has; its superclasses' are theirs (mtweak classes ${(answer.superclasses as string[])[0] ?? "NSObject"}).`));
  return 0;
}
