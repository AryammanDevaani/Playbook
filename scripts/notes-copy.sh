#!/bin/sh
# The notes copy (playbook 4.57): copies a project's own notes into its hub folder, so the phone chat, which can
# read only this repository, knows every project in full. Run from a project's folder, by hub.sh at session start
# and by the SessionEnd hook when the session ends. The project keeps the originals; the copy is never edited by hand.
#
# What is copied: every Markdown file the project's Git tracks inside a `docs/` folder (at any depth), and every
# tracked AGENTS.md and CLAUDE.md. Never code, never env files. A file holding text shaped like a key is skipped
# and named, and so is a file listed in owner/hub/notes-skip.txt (business details, which stay in Claude).
# The copy lands in owner/hub/projects/<Project>/notes/ with the same paths, and files the project no longer has
# are removed from it.
#
# Then it commits only that folder and pushes main with the playbook repo's own key (section 8). Prints nothing
# when all went well.

set -u
repo=$(cd "$(dirname "$0")/.." && pwd)
src=${CLAUDE_PROJECT_DIR:-$PWD}
project=$(basename "$src")
[ "$project" = "_playbook" ] && exit 0
rel="owner/hub/projects/$project/notes"
[ -d "$repo/owner/hub/projects/$project" ] || exit 0
git -C "$src" rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

keys='sk_live_|rk_live_|rzp_live_[A-Za-z0-9]{6}|AIza[0-9A-Za-z_-]{30}|-----BEGIN [A-Z ]*PRIVATE KEY|ghp_[A-Za-z0-9]{20}|github_pat_|xox[bp]-[0-9]'
tmp=$(mktemp -d) || exit 0
trap 'rm -rf "$tmp"' EXIT

# 1. Gather the notes into a clean folder.
git -C "$src" ls-files -- '*.md' | grep -E '(^|/)docs/|(^|/)(AGENTS|CLAUDE)\.md$' | while IFS= read -r f; do
  [ -f "$src/$f" ] && [ ! -L "$src/$f" ] || continue
  # Only real files inside the project: a link (to keys or anything else on the computer) is never followed.
  case "$(cd "$(dirname "$src/$f")" 2>/dev/null && pwd -P)/" in "$(cd "$src" && pwd -P)"/*) ;; *) continue ;; esac
  grep -qxF "$project/$f" "$repo/owner/hub/notes-skip.txt" 2>/dev/null && continue
  if grep -qE "$keys" "$src/$f"; then
    echo "notes-copy: $f was not copied to the hub: it holds text shaped like a key. Move the key into .env.local (4.44)."
    continue
  fi
  mkdir -p "$tmp/$(dirname "$f")" && cp -P "$src/$f" "$tmp/$f"
done

# 2. Make the hub copy match it exactly.
mkdir -p "$repo/$rel"
rsync -a --no-links --delete --checksum "$tmp/" "$repo/$rel/" || { echo "notes-copy: could not update the hub copy for $project."; exit 0; }

# 3. Commit only this project's copy, on main, then push.
[ "$(git -C "$repo" symbolic-ref --short HEAD 2>/dev/null)" = "main" ] || { echo "notes-copy: _playbook is not on main, so $project's notes copy was left uncommitted."; exit 0; }
git -C "$repo" add -A -- "$rel" 2>/dev/null || { echo "notes-copy: _playbook is busy (another session); $project's notes copy waits for the next run."; exit 0; }
if ! git -C "$repo" diff --cached --quiet -- "$rel"; then
  git -C "$repo" commit -q -m "Hub: notes copy of $project

Made by scripts/notes-copy.sh from the project's own docs (4.57); never edited by hand." -- "$rel" \
    || { echo "notes-copy: could not commit $project's notes copy; it waits for the next run."; exit 0; }
fi
[ -n "$(git -C "$repo" rev-list origin/main..main 2>/dev/null)" ] || exit 0
[ -f "$src/.env.local" ] && export PLAYBOOK_ENV="$src/.env.local"
export GIT_TERMINAL_PROMPT=0
git -C "$repo" push -q origin main 2>/dev/null && exit 0
# GitHub has newer hub work (the phone chat): replay this commit on top, only when nothing else is half-done here.
if [ -z "$(git -C "$repo" status --porcelain 2>/dev/null)" ] \
  && git -C "$repo" pull -q --rebase origin main 2>/dev/null \
  && git -C "$repo" push -q origin main 2>/dev/null; then
  exit 0
fi
echo "notes-copy: $project's notes copy is committed in _playbook but not on GitHub yet (no playbook key in this project's .env.local, or other work is open there); the next push carries it."
exit 0
