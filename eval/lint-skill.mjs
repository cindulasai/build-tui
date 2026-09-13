#!/usr/bin/env node
import { readFileSync, existsSync, readdirSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const skillDir = join(root, "skills", "build-tui");
const only = process.argv.find((a) => a.startsWith("--only="))?.split("=")[1];
const errors = [];
const fail = (m) => errors.push(m);
const read = (p) => (existsSync(p) ? readFileSync(p, "utf8") : (fail(`missing: ${p}`), ""));
const ids = (text) => new Set(text.match(/\b(?:UX|SEC)-\d+\b/g) ?? []);
const parseJSON = (text, path) => {
  try {
    return JSON.parse(text || "{}");
  } catch (e) {
    fail(`invalid JSON: ${path}: ${e.message}`);
    return {};
  }
};

function checkPlugin() {
  const pluginPath = join(root, ".claude-plugin", "plugin.json");
  const plugin = parseJSON(read(pluginPath), pluginPath);
  const marketPath = join(root, ".claude-plugin", "marketplace.json");
  const market = parseJSON(read(marketPath), marketPath);
  if (plugin.name !== "build-tui") fail("plugin.json name must be build-tui");
  if (!/^\d+\.\d+\.\d+$/.test(plugin.version ?? "")) fail("plugin.json version must be semver");
  const entry = market.plugins?.find((p) => p.name === "build-tui");
  if (!entry) fail("marketplace.json must list build-tui");
  else if (entry.version !== plugin.version) fail("marketplace version != plugin version");
}

function checkContract() {
  const contract = ids(read(join(skillDir, "references", "contract.md")));
  const rubric = ids(read(join(root, "eval", "rubric.md")));
  if (contract.size === 0) fail("contract.md has no UX-/SEC- ids");
  for (const id of contract) if (!rubric.has(id)) fail(`rubric missing ${id}`);
  for (const id of rubric) if (!contract.has(id)) fail(`rubric has unknown ${id}`);
}

function checkSkill() {
  const text = read(join(skillDir, "SKILL.md")).replace(/^\uFEFF/, "");
  if (!text) return;
  const fm = text.match(/^---\r?\n([\s\S]*?)\r?\n---/);
  if (!fm) return fail("SKILL.md missing frontmatter");
  const name = fm[1].match(/^name:\s*(.+)$/m)?.[1].trim();
  const desc = fm[1].match(/^description:\s*(.+)$/m)?.[1].trim() ?? "";
  if (name !== "build-tui") fail("frontmatter name must be build-tui");
  if (!desc.startsWith("Use when")) fail("description must start with 'Use when'");
  if (desc.length > 500) fail(`description ${desc.length} chars > 500`);
  const lines = text.split(/\r?\n/).length;
  if (lines > 300) fail(`SKILL.md ${lines} lines > 300`);
  for (const sub of ["references", "templates"]) {
    const dir = join(skillDir, sub);
    for (const f of existsSync(dir) ? readdirSync(dir) : []) {
      if (!text.includes(`${sub}/${f}`)) fail(`orphan ${sub}/${f} not referenced in SKILL.md`);
    }
  }
  for (const raw of text.match(/\b(?:references|templates)\/[\w.-]+/g) ?? []) {
    const ref = raw.replace(/\.+$/, "");
    if (!existsSync(join(skillDir, ref))) fail(`SKILL.md references missing ${ref}`);
  }
}

const checks = { plugin: checkPlugin, contract: checkContract, skill: checkSkill };
if (only && !(only in checks)) fail(`unknown scope ${only}`);
for (const [key, fn] of Object.entries(checks)) if (!only || only === key) fn();
if (errors.length) {
  console.error(errors.map((e) => `FAIL ${e}`).join("\n"));
  process.exit(1);
}
console.log(`OK ${only ?? "all"}`);
