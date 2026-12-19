// SPDX-License-Identifier: MIT
import { expect, test } from "bun:test";
import { spawnSync } from "node:child_process";
import { mkdtempSync, mkdirSync, readFileSync, readdirSync, writeFileSync, existsSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { deb, fields } from "../src/deb";
import { checkBundle, checkId, checkName, write } from "../src/new";
import { rootlessPaths } from "../src/package";
import { find } from "../src/project";
import { gesture, signature, system, type } from "../src/agent";
import { skillFolder, targets } from "../src/skill";

process.env.MTWEAK_NO_MAIN = "1";
const { parse } = await import("../src/main");

const enc = new TextEncoder();
const tweak = {
  name: "Demo",
  control: "Package: dev.example.demo\nName: Demo\nVersion: 1.2.3\nArchitecture: iphoneos-arm64\nDepends: mobilesubstrate\nDescription: A demo.\n",
  dylib: new Uint8Array(3000).fill(7),
  filter: enc.encode('{ Filter = { Bundles = ( "com.apple.springboard" ); }; }\n'),
  scripts: { postinst: enc.encode("#!/var/jb/bin/sh\nexit 0\n") },
};

/** Unpacks a .deb with the system's ar and tar: what a real reader makes of it. */
function unpack(data: Uint8Array) {
  const dir = mkdtempSync(join(tmpdir(), "mtweak-test-"));
  writeFileSync(join(dir, "x.deb"), data);
  const sh = (cmd: string) => spawnSync("sh", ["-c", cmd], { cwd: dir, encoding: "utf8" });
  expect(sh("ar -x x.deb").status).toBe(0);
  mkdirSync(join(dir, "c"));
  expect(sh("tar -xzf control.tar.gz -C c").status).toBe(0);
  return {
    members: sh("ar -t x.deb").stdout.trim().split("\n"),
    files: sh("tar -tzf data.tar.gz").stdout.trim().split("\n"),
    modes: sh("tar -tvzf data.tar.gz").stdout,
    control: readFileSync(join(dir, "c", "control"), "utf8"),
    postinst: readFileSync(join(dir, "c", "postinst"), "utf8"),
    library: sh("tar -xzOf data.tar.gz ./$(tar -tzf data.tar.gz | grep dylib | sed 's|^./||') | wc -c").stdout.trim(),
  };
}

test("a rootless package: under /var/jb, iphoneos-arm64, scripts by /var/jb/bin/sh", () => {
  const made = deb(tweak, "rootless", 1800000000);
  expect(made.file).toBe("dev.example.demo_1.2.3_iphoneos-arm64.deb");
  const got = unpack(made.data);
  expect(got.members).toEqual(["debian-binary", "control.tar.gz", "data.tar.gz"]);
  expect(got.files).toContain("./var/jb/Library/MobileSubstrate/DynamicLibraries/Demo.dylib");
  expect(got.files).toContain("./var/jb/Library/MobileSubstrate/DynamicLibraries/Demo.plist");
  expect(got.files).toContain("./var/jb/");
  expect(fields(got.control).Architecture).toBe("iphoneos-arm64");
  expect(fields(got.control)["Installed-Size"]).toBe("3");
  expect(got.postinst.startsWith("#!/var/jb/bin/sh\n")).toBe(true);
  expect(got.library).toBe("3000");
  expect(got.modes).toContain("rwxr-xr-x");
});

test("a RootHide package: from the root, iphoneos-arm64e, scripts by /bin/sh", () => {
  const made = deb(tweak, "roothide", 1800000000);
  expect(made.file).toBe("dev.example.demo_1.2.3_iphoneos-arm64e.deb");
  const got = unpack(made.data);
  expect(got.files).toContain("./Library/MobileSubstrate/DynamicLibraries/Demo.dylib");
  expect(got.files.some((f) => f.includes("var/jb"))).toBe(false);
  expect(fields(got.control).Architecture).toBe("iphoneos-arm64e");
  expect(got.postinst.startsWith("#!/bin/sh\n")).toBe(true);
});

test("the same input and date give the same bytes", () => {
  expect(deb(tweak, "rootless", 1800000000).data).toEqual(deb(tweak, "rootless", 1800000000).data);
});

test("a control file without Package is refused", () => {
  expect(() => deb({ ...tweak, control: "Name: Demo\nVersion: 1\n" }, "rootless", 1)).toThrow("Package");
});

test("arguments: flags with and without values, and the rest", () => {
  expect(parse(["Name", "--template", "hook", "--yes", "--id=dev.a.b"])).toEqual({ args: ["Name"], flags: { template: "hook", yes: "", id: "dev.a.b" } });
  expect(parse(["--deb", "--device", "Test Duo"]).flags).toEqual({ deb: "", device: "Test Duo" });
});

test("names, package ids and bundles are checked", () => {
  expect(checkName("MyTweak")).toBeNull();
  expect(checkName("my tweak")).not.toBeNull();
  expect(checkName("9lives")).not.toBeNull();
  expect(checkId("dev.you.mytweak")).toBeNull();
  expect(checkId("MyTweak")).not.toBeNull();
  expect(checkBundle("com.apple.springboard")).toBeNull();
  expect(checkBundle("springboard")).not.toBeNull();
});

for (const template of ["reach", "hook", "app", "theos"]) {
  test(`the ${template} template is filled in and is a project`, () => {
    const folder = join(mkdtempSync(join(tmpdir(), "mtweak-new-")), "Spin");
    write({ name: "Spin", id: "dev.you.spin", template, bundle: "com.apple.Preferences", folder });
    const all = readdirSync(folder);
    expect(all).toContain("Spin.plist");
    expect(all).toContain(".gitignore");
    expect(readFileSync(join(folder, "Spin.plist"), "utf8")).toContain("com.apple.Preferences");
    expect(fields(readFileSync(join(folder, "control"), "utf8")).Package).toBe("dev.you.spin");
    for (const name of all) expect(readFileSync(join(folder, name), "utf8")).not.toMatch(/__(NAME|ID|BUNDLE)__/);
    const project = find(folder);
    expect(project.config.name).toBe("Spin");
    expect(project.config.build).toBe(template === "theos" ? "theos" : "clang");
    if (template === "theos") expect(readFileSync(join(folder, "Makefile"), "utf8")).toContain("Spin_FILES = Tweak.x");
    else expect(existsSync(join(folder, "Spin.m"))).toBe(true);
    expect(rootlessPaths(project)).toEqual([]);
  });
}

test("a folder that is not empty is not written into", () => {
  const folder = mkdtempSync(join(tmpdir(), "mtweak-full-"));
  writeFileSync(join(folder, "mine.txt"), "x");
  expect(() => write({ name: "A", id: "dev.a.b", template: "reach", bundle: "com.apple.springboard", folder })).toThrow("not empty");
});

test("source that names /var/jb is noticed", () => {
  const folder = join(mkdtempSync(join(tmpdir(), "mtweak-jb-")), "P");
  write({ name: "P", id: "dev.a.p", template: "reach", bundle: "com.apple.springboard", folder });
  writeFileSync(join(folder, "Extra.m"), '// x\nNSString *p = @"/var/jb/Library/x";\n');
  expect(rootlessPaths(find(folder))).toEqual(["Extra.m:2"]);
});

test("a type encoding reads as C", () => {
  expect(type("v")[0]).toBe("void");
  expect(type("@\"NSString\"16")).toEqual(["NSString *", "16"]);
  expect(type("{CGRect={CGPoint=dd}{CGSize=dd}}16")).toEqual(["CGRect", "16"]);
  expect(type("^{CGContext=}")[0]).toBe("CGContext *");
  expect(type("@?")[0]).toBe("id /* block */");
  expect(type("rQ")[0]).toBe("unsigned long long");
});

test("a method reads as its declaration", () => {
  expect(signature("-", "viewDidAppear:", "v20@0:8B16")).toBe("- (void)viewDidAppear:(BOOL)a1");
  expect(signature("-", "setTitle:forState:", "v32@0:8@16Q24")).toBe("- (void)setTitle:(id)a1 forState:(unsigned long long)a2");
  expect(signature("+", "sharedInstance", "@16@0:8")).toBe("+ (id)sharedInstance");
  expect(signature("-", "frame", "{CGRect={CGPoint=dd}{CGSize=dd}}16@0:8")).toBe("- (CGRect)frame");
  expect(signature("-", "tableView:cellForRowAtIndexPath:", "@32@0:8@16@24")).toBe("- (id)tableView:(id)a1 cellForRowAtIndexPath:(id)a2");
});

test("UIKit's own classes are told from an app's", () => {
  for (const name of ["UIView", "_UIBarBackground", "UIKit.NavigationBarContentView", "SwiftUI._UIInheritedView", "_TtGC7SwiftUI14_UIHostingViewV4Main4Root_", "_TtCC5UIKit20ScrollEdgeEffectView12BackdropView"]) expect(system(name)).toBe(true);
  for (const name of ["ICNoteBrowseViewController", "SBIconView", "NotesBackgroundView", "MyApp.CartView", "XYBannerView"]) expect(system(name)).toBe(false);
});

test("a gesture reads as the method it calls", () => {
  expect(gesture("UITapGestureRecognizer (action=respondToTapGesture:, target=<ICTK2TextView 0x10500 frame=(0 0; 1 1)")).toBe("UITapGestureRecognizer -[ICTK2TextView respondToTapGesture:]");
  expect(gesture("PKDrawingGestureRecognizer")).toBe("PKDrawingGestureRecognizer");
});

test("the skill is whole and goes where an agent looks", () => {
  const folder = skillFolder();
  const text = readFileSync(join(folder, "SKILL.md"), "utf8");
  expect(text.startsWith("---\n")).toBe(true);
  expect(text).toContain("name: mtweak");
  // Every file it sends the reader to is there.
  for (const [, file] of text.matchAll(/\]\(([a-z-]+\.md)\)/g)) expect(existsSync(join(folder, file))).toBe(true);
  const home = mkdtempSync(join(tmpdir(), "mtweak-home-"));
  expect(targets({}, home)).toEqual([join(home, ".agents", "skills")]);
  mkdirSync(join(home, ".claude"));
  expect(targets({}, home)).toEqual([join(home, ".claude", "skills")]);
  expect(targets({ for: "codex" }, home)).toEqual([join(home, ".codex", "skills")]);
  expect(() => targets({ for: "nobody" }, home)).toThrow("--for");
});
