#!/bin/sh
# Checks that the playbook is organised and consistent (playbook section 8, “Kept accurate
# and up to date”). Run it before every commit to _playbook; it changes nothing.
#
#
# Usage:
#   sh check-playbook.sh     prints each problem, exits 1 if there is any

set -eu
here=$(cd "$(dirname "$0")" && pwd)

python3 -I - "$(dirname "$here")" <<'PY'
import datetime, glob, os, re, sys
root = sys.argv[1]
problems, warnings = [], []
read = lambda p: open(p, encoding="utf-8").read()
core_path = os.path.join(root, "ENGINEERING_PLAYBOOK.md")
core = read(core_path)

# 1. README is the guide: it names every top-level file and folder.
readme = os.path.join(root, "README.md")
guide = read(readme) if os.path.exists(readme) else ""
if not guide:
    problems.append("README.md is missing")
for entry in sorted(os.listdir(root)):
    if entry.startswith(".") and entry not in (".gitattributes", ".gitignore"):
        continue
    if entry == "README.md":
        continue
    shown = entry + "/" if os.path.isdir(os.path.join(root, entry)) else entry
    if f"`{shown}`" not in guide:
        problems.append(f"README.md does not name `{shown}` in its table of what is where")

# 1b. No project’s name and no personal word in a general file (everything outside owner/).
names_file = os.path.join(root, "owner", "projects.txt")
lines = open(names_file, encoding="utf-8").read().splitlines() if os.path.exists(names_file) else []
ordinary = {l.split(":", 1)[1].strip() for l in lines if l.startswith("# ordinary-word:")}  # plain words general rules also use
projects = [l.strip() for l in lines if l.strip() and not l.startswith("#") and l.strip() not in ordinary]
words_file = os.path.join(root, "owner", "personal-words.txt")  # the owner's names, accounts, domains and IDs
words = [l.strip() for l in open(words_file, encoding="utf-8").read().splitlines() if l.strip() and not l.startswith("#")] if os.path.exists(words_file) else []
for dirpath, dirs, files in os.walk(root):
    rel = os.path.relpath(dirpath, root)
    dirs[:] = [d for d in dirs if not d.startswith(".") and not (rel == "." and d in ("owner", "temp"))]  # temp/: ignored working files (4.22)
    for fn in files:
        if not fn.endswith((".md", ".sh", ".json", ".txt", ".mjs")):
            continue
        path = os.path.join(dirpath, fn)
        text = read(path)
        for name in projects:
            if re.search(r"(?<![\w-])" + re.escape(name) + r"(?![\w-])", text):
                problems.append(f"{os.path.relpath(path, root)} names the project {name}: project names belong only in owner/")
        for word in words:
            if word.lower() in text.lower():
                problems.append(f"{os.path.relpath(path, root)} holds “{word}” from owner/personal-words.txt: personal details belong only in owner/")

# 1c. Curly quotation marks and apostrophes in every general Markdown file, outside code.
for dirpath, dirs, files in os.walk(root):
    rel = os.path.relpath(dirpath, root)
    dirs[:] = [d for d in dirs if not d.startswith(".") and not (rel == "." and d in ("owner", "temp"))]
    for fn in files:
        if fn.endswith(".md"):
            path = os.path.join(dirpath, fn)
            prose = re.sub(r"```.*?```|`[^`\n]*`|<!--.*?-->", "", read(path), flags=re.S)
            if re.search(r"['\"]", prose):
                problems.append(f"{os.path.relpath(path, root)} has a straight quotation mark or apostrophe outside code: use ’ “ ”")

# 2. Version: header, visible line and newest changelog entry agree.
head = re.search(r"<!-- PLAYBOOK-VERSION: (\S+) -->", core)
date = re.search(r"<!-- PLAYBOOK-UPDATED: (\S+) -->", core)
line = re.search(r"^Version (\S+) - updated (\S+)\.", core, re.M)
log = re.search(r"^- (\d+\.\d+\.\d+) \((\d{4}-\d\d-\d\d)\)", read(os.path.join(root, "CHANGELOG.md")), re.M)
if not (head and date and line and log):
    problems.append("version header, version line or changelog entry is missing")
else:
    if not (head.group(1) == line.group(1) == log.group(1)):
        problems.append(f"versions disagree: header {head.group(1)}, line {line.group(1)}, changelog {log.group(1)}")
    if not (date.group(1) == line.group(2)):
        problems.append(f"dates disagree: header {date.group(1)}, line {line.group(2)}")

# 3. Every topic file is in the index, has the standard top, and the index names no missing file.
topics = sorted(glob.glob(os.path.join(root, "playbook", "*.md")))
indexed = set(re.findall(r"\]\(playbook/([\w-]+\.md)\)", core))
names = {os.path.basename(t) for t in topics}
for n in sorted(names - indexed):
    problems.append(f"playbook/{n} is not in the index of the core")
for n in sorted(indexed - names):
    problems.append(f"the index names playbook/{n}, which does not exist")

# 4. Every section heading exists once; the index row lists the sections its file holds.
sections = {}
def heads(text, where):
    for num in re.findall(r"^### (\d+\.\d+)\b", text, re.M):
        sections.setdefault(num, []).append(where)
heads(core, "core")
today = datetime.date.today()
for t in topics:
    text, n = read(t), os.path.basename(t)
    if not text.startswith("<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY"):
        problems.append(f"playbook/{n} does not start with the standard comment")
    if f"the master is _playbook/playbook/{n}." not in text.split("\n", 1)[0]:
        problems.append(f"playbook/{n}: the first line names the wrong master file")
    if not re.search(r"^# Playbook topic: ", text, re.M):
        problems.append(f"playbook/{n} has no “# Playbook topic:” title")
    heads(text, n)
    row = re.search(r"\]\(playbook/" + re.escape(n) + r"\) \|[^|]*\|([^|]*)\|", core)
    listed = set(re.findall(r"(?<![\d.])(\d+\.\d+)(?![\d.])", row.group(1))) if row else set()
    own = set(re.findall(r"^### (\d+\.\d+)\b", text, re.M))
    if row and listed != own:
        problems.append(f"playbook/{n}: the index lists {sorted(listed)} but the file holds {sorted(own)}")
    # 5. Reference files carry a check date no older than six months.
    is_ref = "This file is **reference**" in text
    checked = re.search(r"^Last checked: (\d{4}-\d\d-\d\d)\.", text, re.M)
    if is_ref and not checked:
        problems.append(f"playbook/{n} is a reference file without “Last checked: date.”")
    if checked:
        age = (today - datetime.date.fromisoformat(checked.group(1))).days
        if age > 183:
            warnings.append(f"playbook/{n} was last checked {age} days ago: re-check it against its sources")
for num, where in sections.items():
    if len(where) > 1:
        problems.append(f"section {num} is a heading in more than one place: {', '.join(where)}")
# The core’s own sections (0 to 8) count as existing.
for num in re.findall(r"^## (\d+(?:\.\d+)?)\.? ", core, re.M):
    sections.setdefault(num, ["core"])

# 6. Every 4.x a rule cites exists.
for path in [core_path] + topics:
    text = read(path)
    for num in sorted(set(re.findall(r"(?<![\d.\w])(4\.\d{1,2})(?![\d.]\d)", text))):
        if num not in sections:
            problems.append(f"{os.path.relpath(path, root)} cites {num}, which does not exist")

for w in warnings:
    print("warning: " + w)
for p in problems:
    print("problem: " + p)
if problems:
    sys.exit(1)
top = max(int(k.split(".")[1]) for k in sections if k.startswith("4."))
print(f"playbook: OK ({len(topics)} topic files; next free section number 4.{top + 1})")
PY
