// Puts a project's env files into the one format (playbook 4.44): the order, sections and comments of the project’s
// `.env.example`, each section only where the file holds one of its names, then any name the template lacks under
// “# Not in .env.example yet”. Values are never printed or changed: every NAME=value line is kept exactly once,
// checked before writing. It refuses a file with a name typed twice or a line that is not NAME=value.
// Run from the project folder, on any computer with Node: node ../_playbook/scripts/organise-env.mjs .env.local …
// With no file named, it organises every .env.* file but .env.example.

import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs";

const NAME = /^([A-Z][A-Z0-9_]*)=/;
if (!existsSync(".env.example")) throw new Error("No .env.example here: run this from the project folder");

// The template, split into its sections (runs of lines between blank lines); the first is its own header.
const blocks = readFileSync(".env.example", "utf8").split("\n").reduce((all, line) => {
    if (line.trim() === "") { if (all.at(-1).length) all.push([]); } else all.at(-1).push(line);
    return all;
}, [[]]).filter((block) => block.length);
const templateNames = new Set(blocks.flat().map((line) => NAME.exec(line)?.[1]).filter(Boolean));

const files = process.argv.slice(2).length ? process.argv.slice(2) : readdirSync(".").filter((f) => f.startsWith(".env.") && f !== ".env.example");
let failed = false;
for (const path of files) {
    const entries = new Map();
    let stop = "";
    for (const line of readFileSync(path, "utf8").split("\n")) {
        if (line.trim() === "" || line.trimStart().startsWith("#")) continue;
        const name = NAME.exec(line)?.[1];
        if (!name) { stop = "a line that is not NAME=value (a value over several lines?)"; break; }
        if (entries.has(name)) { stop = `${name} is typed twice: keep the right one, delete the other`; break; }
        entries.set(name, line);
    }
    if (stop) { console.log(`${path}: not changed, ${stop}`); failed = true; continue; }

    const out = [];
    for (const block of blocks.slice(1)) {
        if (!block.some((line) => entries.has(NAME.exec(line)?.[1] ?? ""))) continue;
        for (const line of block) {
            const name = NAME.exec(line)?.[1];
            if (!name) out.push(line);
            else if (entries.has(name)) out.push(entries.get(name));
        }
        out.push("");
    }
    const extra = [...entries.keys()].filter((name) => !templateNames.has(name));
    if (extra.length) out.push("# Not in .env.example yet", ...extra.map((name) => entries.get(name)), "");
    const text = out.join("\n").replace(/\n+$/, "") + "\n";

    // Nothing may be lost or altered: the same NAME=value lines, each once.
    const kept = text.split("\n").filter((line) => NAME.test(line)).sort();
    if (JSON.stringify(kept) !== JSON.stringify([...entries.values()].sort())) { console.log(`${path}: not changed, lines would differ`); failed = true; continue; }
    writeFileSync(path, text);
    console.log(`${path}: ${entries.size} settings in the template’s order${extra.length ? `; not in the template: ${extra.join(", ")}` : ""}`);
}
if (failed) process.exitCode = 1;
