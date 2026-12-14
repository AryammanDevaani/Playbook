/**
 * playbook-scan.mjs: the playbook’s shared quality scan (4.20 “Checks”, 4.12). It searches the project’s own
 * source and documents for the slips the playbook forbids that neither the type checker nor the linter catches,
 * names each with its fix, and exits with 1 when it finds any. It reads files only and changes nothing.
 *
 *   node scripts/playbook-scan.mjs          (part of `npm run check`, on the computer and on the code host)
 *
 * A copy of `_playbook/templates/scripts/playbook-scan.mjs`: never edit it here; the setup check names a copy
 * that differs. The project’s own rules and exceptions go in `playbook-scan.json` beside `package.json`:
 *
 *   { "folders": ["src", "scripts"],                 the source folders (default: those of the usual names)
 *     "off": [{ "rule": "rounded", "why": "…" }],    a rule this project does not follow, with the reason
 *     "except": [{ "rule": "colour", "path": "src/lib/theme.ts", "why": "the palette’s one home" }] }
 *
 * A path ending in “/” covers a folder. Every exception carries its reason (4.20: never worked around in code).
 * Plain JavaScript with no packages, so any Node from 18 runs it in any project.
 */

import { execFileSync } from "node:child_process";
import { existsSync, readdirSync, readFileSync, statSync } from "node:fs";
import { basename, join, sep } from "node:path";

const SELF = "scripts/playbook-scan.mjs";
const config = existsSync("playbook-scan.json") ? JSON.parse(readFileSync("playbook-scan.json", "utf8")) : {};
const SKIP_DIRS = new Set(["node_modules", ".next", ".git", "dist", "build", "out", "coverage", ".vercel", ".turbo", "public", "temp"]);
const SOURCE = /\.(ts|tsx|mts|cts|js|jsx|mjs|cjs|css)$/;
const folders = config.folders ?? ["app", "components", "lib", "src", "pages", "scripts", "tests"].filter((f) => existsSync(f));

const tidy = (path) => path.split(sep).join("/");
function walk(dir, keep) {
  if (!existsSync(dir)) return [];
  return readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) return SKIP_DIRS.has(entry.name) ? [] : walk(path, keep);
    return keep(entry.name) ? [tidy(path)] : [];
  });
}
const rootSource = readdirSync(".").filter((n) => SOURCE.test(n) && statSync(n).isFile());
const files = [...rootSource, ...folders.flatMap((f) => walk(f, (n) => SOURCE.test(n)))];

/** The code without its comments, so a sentence that mentions a thing does not trip a rule about code. */
const withoutComments = (text) => text.replace(/\/\*[\s\S]*?\*\//g, "").replace(/(^|[^:"'`\\])\/\/[^\n]*/g, "$1");
const at = (file, place) => (place.endsWith("/") ? file.startsWith(place) : file === place);
const excused = (rule, file) => (config.except ?? []).some((e) => e.rule === rule && at(file, e.path));
const isOff = (rule) => (config.off ?? []).some((o) => o.rule === rule);
/** The one home of the palette and the fonts, by the usual names; others go in `except`. */
const themeHome = (file) => /(^|\/)(theme|tokens|palette|colou?rs)\.[a-z]+$|(^|\/)globals?\.css$|(^|\/)tailwind\.config\.[a-z]+$/.test(file);

const RULES = [
  { id: "opening-comment", name: "no opening comment", fix: "start the file with a plain comment on what it is for (4.12)",
    broken: (f, text) => !/^﻿?\s*(\/\/|\/\*)/.test(text) && !/^#!.*\n\s*(\/\/|\/\*)/.test(text) },
  { id: "any", name: "an `any` type", fix: "name the real type, or `unknown` and narrow it (4.20)",
    broken: (f, t, code) => /\.(ts|tsx|mts|cts)$/.test(f) && /(:\s*any\b|\bas any\b|<any>|\bany\[\])/.test(code) },
  { id: "check-off", name: "a check switched off (@ts-ignore, @ts-expect-error, @ts-nocheck, eslint-disable)",
    fix: "fix what the check found (4.20)", broken: (f, text) => /@ts-ignore|@ts-expect-error|@ts-nocheck|eslint-disable/.test(text) },
  { id: "colour", name: "a colour typed outside the palette", fix: "use a token from the theme file (4.20, 4.12)",
    broken: (f, t, code) => !themeHome(f) && /#[0-9A-Fa-f]{6}\b|#[0-9A-Fa-f]{3}\b(?![\w-])|\brgba?\(\s*\d/.test(code) },
  { id: "font", name: "a font set inline", fix: "use the font classes or variables from the theme (4.20)",
    broken: (f, t, code) => !themeHome(f) && /fontFamily\s*:|font-family\s*:/.test(code) && !f.endsWith(".css") },
  { id: "gradient", name: "a gradient", fix: "solid colours only (4.12)",
    broken: (f, t, code) => /\bbg-gradient-|\b(linear|radial|conic)-gradient\(/.test(code) },
  { id: "small-box-text", name: "a typing box with text under 16px", fix: "16px or more, or an iPhone zooms the page (4.12)",
    broken: (f, t, code) => /\.(tsx|jsx)$/.test(f) && /<(input|textarea|select)\b(?:(?!\/>)[\s\S]){0,600}?\btext-(xs|sm)\b/.test(code) },
  { id: "img", name: "an <img> tag", fix: "use next/image (4.16, 4.39)",
    broken: (f, t, code) => /\.(tsx|jsx)$/.test(f) && /<img\b/.test(code) },
  { id: "console-log", name: "console.log left in", fix: "remove it, or console.error / console.warn for the server log (4.20)",
    broken: (f, t, code) => !f.startsWith("scripts/") && /console\.log\(/.test(code) },
  { id: "unfinished", name: "an unfinished marker (TODO, FIXME, HACK, XXX)", fix: "finish it, or record it in docs/TECH_DEBT.md (4.20)",
    broken: (f, text) => /\b(TODO|FIXME|HACK|XXX)\b/.test(text) },
  { id: "emoji", name: "an emoji", fix: "clean text only (4.12)",
    broken: (f, text) => /[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]/u.test(text) },
  { id: "encoding", name: "a byte-order mark, a tab, or text saved in the wrong encoding", fix: "UTF-8 without BOM, spaces (4.13)",
    broken: (f, text) => text.charCodeAt(0) === 0xfeff || /\t/.test(text) || /â€|Ã[¤©¨¢]/.test(text) },
  { id: "file-name", name: "a capital letter or an underscore in a file name", fix: "lowercase with dashes (4.12)",
    broken: (f) => /[A-Z_]/.test(basename(f).replace(/\[[^\]]+\]/g, "")) },
];

let failures = 0;
function report(name, fix, lines) {
  if (lines.length === 0) return;
  failures += lines.length;
  console.error(`\n${name}\n  fix: ${fix}`);
  for (const line of lines) console.error(`  ${line}`);
}

for (const rule of RULES) {
  if (isOff(rule.id)) continue;
  const broken = files.filter((f) => {
    if (f === SELF && !["opening-comment", "file-name", "encoding"].includes(rule.id)) return false;
    if (excused(rule.id, f)) return false;
    const text = readFileSync(f, "utf8");
    return rule.broken(f, text, withoutComments(text));
  });
  report(`${rule.name} [${rule.id}]`, rule.fix, broken);
}

/**
 * Straight quotation marks in what a person reads (4.12, owner 2026-11-04): the project’s own documents. Code
 * spans and blocks, web addresses and HTML keep straight ones. The synced playbook copy is the master’s concern,
 * and a block a tool manages is the tool’s.
 */
if (!isOff("straight-quotes")) {
  const docs = ["README.md", "AGENTS.md", "CLAUDE.md", ...walk("docs", (n) => n.endsWith(".md"))].filter((f) => existsSync(f));
  const lines = docs.filter((f) => !excused("straight-quotes", f)).flatMap((f) => {
    let fenced = false, managed = false;
    const bad = readFileSync(f, "utf8").split("\n").flatMap((line, i) => {
      // A block a tool writes and rewrites itself (Next.js between its BEGIN and END markers, ai-tooling) is not ours.
      if (/^<!-- BEGIN:/.test(line)) { managed = true; return []; }
      if (/^<!-- END:/.test(line)) { managed = false; return []; }
      if (/^\s*(```|~~~)/.test(line)) { fenced = !fenced; return []; }
      if (managed || fenced || /^\s*(@|<!--|\|?\s*-{3,})/.test(line)) return [];
      const prose = line.replace(/`[^`]*`/g, "").replace(/<[^>]+>/g, "").replace(/\]\([^)]*\)/g, "]").replace(/https?:\/\/\S+/g, "");
      return /["']/.test(prose) ? [i + 1] : [];
    });
    return bad.length ? [`${f}: line ${bad.slice(0, 5).join(", ")}${bad.length > 5 ? ", …" : ""}`] : [];
  });
  report("a straight quotation mark in a document [straight-quotes]", "use ’ ‘ “ ” (straight ones only inside `code`) (4.12)", lines);
}

/** A secret in a file Git keeps or would keep (directive 2). Only the file and line are named, never the key. */
if (!isOff("secret")) {
  const SHAPES = /sk_(live|test)_[A-Za-z0-9]{8}|rk_(live|test)_[A-Za-z0-9]{8}|rzp_(live|test)_[A-Za-z0-9]{6}|AIza[0-9A-Za-z_-]{30}|-----BEGIN [A-Z ]*PRIVATE KEY|ghp_[A-Za-z0-9]{20}|github_pat_[A-Za-z0-9_]{20}|xox[bp]-[0-9]|re_[A-Za-z0-9]{8}_[A-Za-z0-9]{16}/;
  const BYTES = /\.(png|jpe?g|webp|avif|gif|ico|svg|woff2?|ttf|otf|pdf|mp4|mov|zip|glb|ogg|wav)$/i;
  let tracked = [];
  try { tracked = execFileSync("git", ["ls-files", "-co", "--exclude-standard", "-z"], { encoding: "utf8" }).split("\0"); } catch { tracked = []; }
  const lines = tracked.filter((f) => f && !BYTES.test(f) && f !== SELF && existsSync(f) && statSync(f).isFile() && statSync(f).size < 2_000_000)
    .filter((f) => !excused("secret", f))
    .flatMap((f) => readFileSync(f, "utf8").split("\n").flatMap((line, i) => (SHAPES.test(line) ? [`${f}: line ${i + 1}`] : [])));
  report("text shaped like a key in a file Git keeps [secret]", "move it to .env.local (4.44); if it was ever pushed, replace the key", lines);
}

if (failures > 0) {
  console.error(`\nPlaybook scan: ${failures} problem${failures === 1 ? "" : "s"} in ${files.length} files.`);
  process.exit(1);
}
console.log(`Playbook scan: ${files.length} files, nothing found.`);
