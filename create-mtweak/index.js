#!/usr/bin/env node
// SPDX-License-Identifier: MIT
// npm create mtweak [NAME] [options]: runs `mtweak new` with the same arguments.
import { spawnSync } from "node:child_process";
import { createRequire } from "node:module";

const mtweak = createRequire(import.meta.url).resolve("mtweak/dist/mtweak.js");
const done = spawnSync(process.execPath, [mtweak, "new", ...process.argv.slice(2)], { stdio: "inherit" });
process.exit(done.status ?? 1);
