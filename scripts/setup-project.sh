#!/bin/sh
# One command to wire a project into the playbook system. Safe to run again: it never overwrites anything
# that already exists, except the synced playbook copy.
#
# Usage:
#   sh setup-project.sh MyProject                          existing folder next to _playbook
#   sh setup-project.sh /path/to/project
#   sh setup-project.sh MyProject --firebase <its-own-id>  also register its one Firebase project
#
# It will:
#   1. add the folder to owner/projects.txt (if missing)
#   2. create CLAUDE.md from templates/CLAUDE.md (if missing)
#   3. create .claude/settings.json with the session hooks and deny rules (if missing)
#   4. create docs/ from templates/docs/ for any file that is missing
#   5. append the playbook pointer to AGENTS.md (creating AGENTS.md if there is none), so any AI agent finds it
#   6. copy the master playbook in (sync-playbook.sh)
#   7. with --firebase <id>: register the project's one allowed Firebase project in owner/firebase-projects.txt
#      (every project needs exactly one; no two projects may share an ID), then check isolation

set -eu
[ $# -ge 1 ] || { echo "Usage: sh setup-project.sh <project folder> [--firebase <id>]" >&2; exit 1; }
project=$1; shift
firebase=""
while [ $# -gt 0 ]; do
  case "$1" in
    --firebase|-FirebaseProject) firebase=${2:-}; shift 2 ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

here=$(cd "$(dirname "$0")" && pwd)   # _playbook/scripts
repo=$(dirname "$here")               # _playbook
root=$(dirname "$repo")
case "$project" in /*) dir=$project ;; *) dir="$root/$project" ;; esac
[ -d "$dir" ] || { echo "Folder not found: $dir" >&2; exit 1; }
dir=$(cd "$dir" && pwd)
name=$(basename "$dir")

# 1. projects.txt (the bare name when the project sits next to _playbook)
if [ "$(dirname "$dir")" = "$root" ]; then entry=$name; else entry=$dir; fi
list="$repo/owner/projects.txt"
if ! grep -qxF "$entry" "$list" 2>/dev/null; then printf '%s\n' "$entry" >> "$list"; echo "projects.txt: added $entry"; fi

# 2. CLAUDE.md
[ -f "$dir/CLAUDE.md" ] || { cp "$repo/templates/CLAUDE.md" "$dir/CLAUDE.md"; echo "created CLAUDE.md"; }

# 3. .claude/settings.json (never merged into an existing one, only reported)
if [ ! -f "$dir/.claude/settings.json" ]; then
  mkdir -p "$dir/.claude" && cp "$repo/templates/settings.json" "$dir/.claude/settings.json"
  echo "created .claude/settings.json"
else
  echo ".claude/settings.json exists: add the hooks and the permissions block from templates/settings.json if they are not there"
fi

# 4. docs skeleton
mkdir -p "$dir/docs"
for f in "$repo"/templates/docs/*; do
  [ -f "$f" ] || continue
  t="$dir/docs/$(basename "$f")"
  [ -f "$t" ] && continue
  sed "s/{{PROJECT}}/$name/g" "$f" > "$t"
  echo "created docs/$(basename "$f")"
done

# 5. AGENTS.md pointer, at the end, outside any tool-managed block
agents="$dir/AGENTS.md"
if ! grep -q 'ENGINEERING_PLAYBOOK\.md' "$agents" 2>/dev/null; then
  cat >> "$agents" <<'EOF'

## Engineering playbook
Read `ENGINEERING_PLAYBOOK.md` (the core of the shared rules; its index names the topic file in `playbook/` to read for each task; synced copies, do not edit here) and `docs/README.md` before starting any task, and follow the list “Always, in this order” in `CLAUDE.md`, whichever AI agent you are. `docs/PROJECT_PROFILE.md` lists the only cloud resources this project may touch. If your tool does not run the session hooks in `.claude/settings.json` by itself, run `sh ../_playbook/scripts/session-start.sh` at the start of every session and `sh ../_playbook/scripts/notes-copy.sh` before it ends.
EOF
  echo "AGENTS.md: added the playbook pointer"
fi

# 6. playbook copy
sh "$here/sync-playbook.sh"

# 7. Firebase registry: one Firebase project per project, never shared
reg="$repo/owner/firebase-projects.txt"
if [ -n "$firebase" ]; then
  if grep -q "^$name=" "$reg" 2>/dev/null; then echo "firebase-projects.txt already lists $name, not changed"
  elif grep -v '^#' "$reg" 2>/dev/null | cut -d= -f2 | grep -qxF "$firebase"; then
    echo "Firebase project '$firebase' already belongs to another project. A Firebase project may belong to only one." >&2; exit 1
  else printf '%s=%s\n' "$name" "$firebase" >> "$reg"; echo "firebase-projects.txt: added $name=$firebase"; fi
elif ! grep -q "^$name=" "$reg" 2>/dev/null; then
  echo "$name has no Firebase project registered. If it uses Firebase, run again with --firebase <id>."
fi
sh "$here/check-isolation.sh"
