/**
 * playbook-page-audit.mjs: the playbook’s shared page audit (4.26). It reads every page the last build wrote and
 * checks each against the rules any of our sites must pass, then the site as a whole (no two pages share a title,
 * a description or a main heading; every internal link leads to a page of the site). It reads files only: no
 * network, no database, no packages, and it changes nothing. It exits with 1 when anything is wrong.
 *
 *   npm run build, then: node scripts/playbook-page-audit.mjs           (or name the folder: … .mjs out)
 *
 * Where the pages are: `.next/server/app` after a Next.js build, else `out/`; a plain site names its folder in
 * `playbook-scan.json` as `"pages": "."`. Exceptions use that file’s `off` and `except` lists (a page’s address
 * as `path`), each with its reason. A copy of `_playbook/templates/scripts/`: never edit it here.
 */

import { existsSync, readdirSync, readFileSync, statSync } from "node:fs";
import { join, relative, sep } from "node:path";

const config = existsSync("playbook-scan.json") ? JSON.parse(readFileSync("playbook-scan.json", "utf8")) : {};
const NEXT = join(".next", "server", "app");
const root = process.argv[2] ?? config.pages ?? (existsSync(NEXT) ? NEXT : existsSync("out") ? "out" : null);
if (!root || !existsSync(root)) { console.error("Page audit: no built pages found; run the build first."); process.exit(1); }
const isNext = root === NEXT;
const SKIP = new Set(["node_modules", ".git", ".next", "temp", "scripts", "tests", "docs"]);

function walk(dir, keep) {
  return readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
    const path = join(dir, e.name);
    if (e.isDirectory()) return SKIP.has(e.name) || e.name.endsWith(".segments") ? [] : walk(path, keep);
    return keep(e.name) ? [path] : [];
  });
}
const tidy = (p) => p.split(sep).join("/");
/** The address a built page answers at; route groups `(name)` are not part of it. */
function routeOf(file) {
  let p = tidy(relative(root, file)).replace(/\.html$/, "").replace(/(^|\/)\([^)]+\)/g, "");
  if (p === "index" || p === "") return "/";
  if (p.endsWith("/index")) p = p.slice(0, -6);
  return `/${p.replace(/^\//, "")}`;
}
const pages = walk(root, (n) => n.endsWith(".html")).filter((f) => !/(^|\/)(_not-found|_global-error|404|500)\.html$/.test(tidy(f)));
/** Every address the site answers: built pages, and in a Next.js build the patterns of pages made on request. */
const known = new Set(pages.map(routeOf));
const patterns = isNext
  ? walk(root, (n) => n === "page.js").map((f) => tidy(relative(root, f)).replace(/\/?page\.js$/, "").replace(/(^|\/)\([^)]+\)/g, ""))
      .filter((p) => p.includes("[")).map((p) => new RegExp(`^/${p.replace(/^\//, "").replace(/\[\[?\.\.\.[^\]]+\]\]?/g, ".+").replace(/\[[^\]]+\]/g, "[^/]+")}/?$`))
  : [];
const publicFiles = existsSync("public") ? new Set(walk("public", () => true).map((f) => `/${tidy(relative("public", f))}`)) : new Set();
const answers = (path) => known.has(path) || known.has(path.replace(/\/$/, "")) || known.has(`${path.replace(/\/$/, "")}.html`)
  || patterns.some((r) => r.test(path)) || publicFiles.has(path) || path.startsWith("/api/") || path.startsWith("/_next/");

const isOff = (rule) => (config.off ?? []).some((o) => o.rule === rule);
const excused = (rule, route) => (config.except ?? []).some((e) => e.rule === rule && (e.path.endsWith("/") ? route.startsWith(e.path) : route === e.path));
const all = (html, re) => [...html.matchAll(re)];
const attr = (tag, name) => (tag.match(new RegExp(`\\s${name}\\s*=\\s*(?:"([^"]*)"|'([^']*)'|([^\\s>]+))`, "i")) ?? []).slice(1).find((v) => v !== undefined);
const text = (s) => s.replace(/<[^>]+>/g, "").replace(/&amp;/g, "&").replace(/&#x27;|&#39;/g, "’").replace(/\s+/g, " ").trim();

const problems = new Map(); // rule → lines
function flag(rule, route, what) {
  if (isOff(rule) || excused(rule, route)) return;
  if (!problems.has(rule)) problems.set(rule, []);
  problems.get(rule).push(`${route}${what ? `: ${what}` : ""}`);
}
const seen = { title: new Map(), description: new Map(), h1: new Map() };
// A payment provider’s key id (Razorpay’s rzp_…) is public by design and is not looked for; its secret is.
const KEY = /sk_(live|test)_[A-Za-z0-9]{8}|rk_(live|test)_[A-Za-z0-9]{8}|-----BEGIN [A-Z ]*PRIVATE KEY|ghp_[A-Za-z0-9]{20}|github_pat_[A-Za-z0-9_]{20}|re_[A-Za-z0-9]{8}_[A-Za-z0-9]{16}/;

for (const file of pages) {
  const route = routeOf(file);
  const html = readFileSync(file, "utf8");
  const head = (html.match(/<head[\s\S]*?<\/head>/i) ?? [""])[0];
  const body = html.slice(head ? html.indexOf(head) + head.length : 0);

  // Head of every page.
  const titles = all(head, /<title[^>]*>([\s\S]*?)<\/title>/gi).map((m) => text(m[1]));
  if (titles.length !== 1 || !titles[0]) flag("title", route, `${titles.length} title(s)`);
  const metas = all(head, /<meta\b[^>]*>/gi).map((m) => m[0]);
  const descs = metas.filter((m) => /name\s*=\s*["']?description/i.test(m)).map((m) => attr(m, "content") ?? "");
  const robots = metas.filter((m) => /name\s*=\s*["']?robots/i.test(m)).map((m) => attr(m, "content") ?? "").join(" ");
  const noindex = /noindex/i.test(robots);
  if (descs.length !== 1 || !descs[0]) flag("description", route, `${descs.length} description(s)`);
  if (titles[0] && descs[0] && titles[0] === descs[0]) flag("description", route, "the same words as the title");
  const viewport = metas.find((m) => /name\s*=\s*["']?viewport/i.test(m));
  if (!viewport) flag("viewport", route, "no viewport");
  else if (/user-scalable\s*=\s*(no|0)|maximum-scale\s*=\s*1(\.0)?\b/i.test(attr(viewport, "content") ?? "")) flag("viewport", route, "blocks zoom");
  if (!metas.some((m) => /charset/i.test(m))) flag("charset", route);
  if (!/<html\b[^>]*\slang\s*=\s*["']?[a-z]/i.test(html)) flag("lang", route);
  const links = all(head, /<link\b[^>]*>/gi).map((m) => m[0]);
  if (!links.some((l) => /rel\s*=\s*["'][^"']*icon/i.test(l))) flag("favicon", route);
  const canon = links.filter((l) => /rel\s*=\s*["']?canonical/i.test(l)).map((l) => attr(l, "href") ?? "");
  if (!noindex && canon.length !== 1) flag("canonical", route, `${canon.length} canonical(s)`);
  if (!noindex && canon[0] && !/^https:\/\//.test(canon[0])) flag("canonical", route, "not an absolute https address");
  if (!noindex && canon[0] && route !== "/" && /^https:\/\/[^/]+\/?$/.test(canon[0])) flag("canonical", route, "points at the home page");
  if (noindex && canon[0] && !canon[0].replace(/\/$/, "").endsWith(route.replace(/\/$/, ""))) flag("canonical", route, "noindex page with a canonical elsewhere");
  const ogUrl = metas.filter((m) => /property\s*=\s*["']?og:url/i.test(m)).map((m) => attr(m, "content"))[0];
  if (ogUrl && canon[0] && ogUrl !== canon[0]) flag("og-url", route, "og:url differs from the canonical");

  // Body.
  if (all(body, /<main\b/gi).length !== 1) flag("main", route, `${all(body, /<main\b/gi).length} <main>`);
  const headings = all(body, /<h([1-6])\b[^>]*>([\s\S]*?)<\/h\1>/gi).map((m) => ({ level: Number(m[1]), words: text(m[2]) }));
  const h1s = headings.filter((h) => h.level === 1);
  if (h1s.length !== 1) flag("h1", route, `${h1s.length} <h1>`);
  if (headings.some((h) => !h.words)) flag("headings", route, "an empty heading");
  headings.forEach((h, i) => { if (i > 0 && h.level > headings[i - 1].level + 1) flag("headings", route, `h${headings[i - 1].level} then h${h.level}`); });
  const visible = text(body.replace(/<script[\s\S]*?<\/script>/gi, "").replace(/<style[\s\S]*?<\/style>/gi, ""));
  if (/lorem ipsum|\bTODO\b|\{\{[^}]*\}\}/i.test(visible)) flag("placeholder", route);
  if (/â€|Ã[¤©¨¢]/.test(visible)) flag("mojibake", route);
  for (const m of all(body, /<img\b[^>]*>/gi)) {
    const alt = attr(m[0], "alt");
    if (alt === undefined) flag("img-alt", route, "an image with no alt");
    // An alt must say what the picture shows (4.10): never a bare word, a number or a view’s label.
    else if (/^(image|photo|picture|img)$/i.test(alt.trim()) || /(^|[-–—:|]\s*)(main\s+)?(detail|view|image|photo|picture|img)\s*\d*$/i.test(alt.trim()) || alt.length > 150) flag("img-alt", route, `alt “${alt.slice(0, 40)}”`);
    // A picture filling a sized box (absolute, or full width and height of it) is sized by that box (4.26).
    const boxed = /style\s*=\s*["'][^"']*(position:\s*absolute|width:\s*100%)/i.test(m[0]) || /class\s*=\s*["'][^"']*\b(absolute|inset-0|h-full|fill)\b/i.test(m[0]);
    if ((!attr(m[0], "width") || !attr(m[0], "height")) && !boxed) flag("img-size", route, "an image with no width and height");
  }
  if (/\stabindex\s*=\s*["']?[1-9]/i.test(body)) flag("tabindex", route, "a tabindex above 0");
  const ids = all(html, /\sid\s*=\s*["']([^"']+)["']/gi).map((m) => m[1]);
  const dupes = [...new Set(ids.filter((id, i) => ids.indexOf(id) !== i))];
  if (dupes.length) flag("duplicate-id", route, dupes.slice(0, 3).join(", "));

  // Links.
  for (const m of all(body, /<a\b[^>]*>/gi)) {
    const href = attr(m[0], "href") ?? "";
    if (/^(https?:\/\/(localhost|127\.0\.0\.1)|file:|javascript:)/i.test(href) || /^http:\/\//i.test(href)) flag("bad-link", route, href.slice(0, 60));
    if (/target\s*=\s*["']?_blank/i.test(m[0]) && !/rel\s*=\s*["'][^"']*noopener/i.test(m[0])) flag("new-tab", route, `${href.slice(0, 60)} lacks noopener`);
    if (href.startsWith("/") && !href.startsWith("//")) {
      const path = decodeURI(href.split(/[?#]/)[0] || "/");
      if (!answers(path)) flag("dead-link", route, path);
      if (/rel\s*=\s*["'][^"']*nofollow/i.test(m[0])) flag("nofollow", route, path);
    }
    if (href.startsWith("#") && href.length > 1 && !ids.includes(decodeURIComponent(href.slice(1)))) flag("dead-link", route, `${href} has no target`);
  }

  // Schema and secrets.
  for (const m of all(html, /<script[^>]*application\/ld\+json[^>]*>([\s\S]*?)<\/script>/gi)) {
    try { JSON.parse(m[1]); } catch { flag("schema", route, "a JSON-LD block that does not parse"); }
  }
  if (KEY.test(html)) flag("secret", route, "text shaped like a key (the name only; look in the page)");

  for (const [kind, value] of [["title", titles[0]], ["description", descs[0]], ["h1", h1s[0]?.words]]) {
    if (!value || noindex) continue;
    seen[kind].set(value, [...(seen[kind].get(value) ?? []), route]);
  }
}

// The site as a whole.
for (const [kind, map] of Object.entries(seen)) {
  for (const [value, routes] of map) if (routes.length > 1) flag(`same-${kind}`, routes.join(", "), `“${value.slice(0, 50)}”`);
}
if (isNext && existsSync(join(".next", "static"))) {
  const maps = walk(join(".next", "static"), (n) => n.endsWith(".map"));
  if (maps.length) flag("source-maps", "/_next/static", `${maps.length} source map(s) served`);
  const js = walk(join(".next", "static"), (n) => n.endsWith(".js")).filter((f) => KEY.test(readFileSync(f, "utf8")));
  for (const f of js) flag("secret", tidy(f), "text shaped like a key in the browser’s JavaScript");
}

let count = 0;
for (const [rule, lines] of problems) {
  count += lines.length;
  console.error(`\n[${rule}] ${lines.length}`);
  for (const l of lines.slice(0, 8)) console.error(`  ${l}`);
  if (lines.length > 8) console.error(`  … and ${lines.length - 8} more`);
}
if (count) { console.error(`\nPage audit: ${count} problem${count === 1 ? "" : "s"} on ${pages.length} pages (4.26).`); process.exit(1); }
console.log(`Page audit: ${pages.length} pages, nothing found.`);
