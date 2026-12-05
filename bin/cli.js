#!/usr/bin/env node
// npx premierecopilot install [--davinci] [--check] [--reinstall] [--mcp <assistant>]
// Runs the platform installer shipped with this package: install.sh on macOS, install.ps1 on Windows.
"use strict";
const { spawnSync } = require("node:child_process");
const path = require("node:path");

const args = process.argv.slice(2).filter((a) => a !== "install");
if (args.includes("-h") || args.includes("--help")) {
  console.log(`Usage: npx premierecopilot install [--davinci] [--check] [--reinstall] [--mcp claude|codex|gemini|cursor|vscode]

Installs the PremiereCopilot panel for Premiere Pro (default) or DaVinci Resolve.
Safe to re-run: an existing install is detected and never duplicated.`);
  process.exit(0);
}

const root = path.join(__dirname, "..");
let r;
if (process.platform === "darwin") {
  r = spawnSync("sh", [path.join(root, "install.sh"), ...args], { stdio: "inherit" });
} else if (process.platform === "win32") {
  const ps = [];
  for (let i = 0; i < args.length; i++) {
    const a = args[i];
    if (a === "--davinci") ps.push("-DaVinci");
    else if (a === "--check") ps.push("-Check");
    else if (a === "--reinstall") ps.push("-Reinstall");
    else if (a === "--mcp") ps.push("-Mcp", args[++i] ?? "");
    else if (a.startsWith("--mcp=")) ps.push("-Mcp", a.slice(6));
    else if (a === "--premiere") continue;
    else { console.error(`Unknown option: ${a}`); process.exit(2); }
  }
  r = spawnSync("powershell", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", path.join(root, "install.ps1"), ...ps], { stdio: "inherit" });
} else {
  console.error("PremiereCopilot runs inside Premiere Pro or DaVinci Resolve on macOS or Windows. This system is not supported.");
  process.exit(1);
}
process.exit(r.status ?? 1);
