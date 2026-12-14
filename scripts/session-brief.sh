#!/bin/sh
# The session brief (playbook 0, items 6, 7 and 9): at session start, prints what the agent must tell the
# owner or act on first, so it never depends on the agent remembering to look. Run by hub.sh.
# 1. The open P1 items in docs/TECH_DEBT.md, one line each.
# 2. The "Next" and "Waiting on the owner" parts of docs/STATUS.md.
# 3. The keys (4.44): brings _keys up to date from GitHub, then names each env file that differs from or is
#    missing in _keys/<project>, and which copy is newer. Only file names are printed, never a value, and
#    nothing is copied: the agent copies the newer one with keys.sh.
# 4. What changed in the playbook since this project's last session: the CHANGELOG lines in between, so the
#    session works from the new rules and acts on them (a marker in .git/ keeps the last version it saw).
# 5. The session docs in docs/sessions/ (4.27), each with its **For:** line, so the chat finds its own.
# Prints nothing for a part with nothing to say.

repo=$(cd "$(dirname "$0")/.." && pwd)
src=${CLAUDE_PROJECT_DIR:-$PWD}
project=$(basename "$src")
[ "$project" = "_playbook" ] && exit 0
cut110() { cut -c1-110; }

# 1. Open P1 items: a bullet, a numbered line or a table row directly under "## P1".
debt="$src/docs/TECH_DEBT.md"
if [ -f "$debt" ]; then
  items=$(awk '/^## P1/{on=1; next} /^## /{on=0} on' "$debt" \
    | sed -n -e 's/^- //p' -e 's/^[0-9][0-9]*\. //p' -e 's/^| *[0-9][0-9]* *| *\([^|]*\)|.*/\1/p' \
    | sed -e 's/\*\*//g' -e 's/[[:space:]]*$//' | cut110)
  if [ -n "$items" ]; then
    echo "brief: open P1 items in docs/TECH_DEBT.md ($(printf '%s\n' "$items" | wc -l | tr -d ' ')); tell the owner in a few lines:"
    printf '%s\n' "$items" | sed 's/^/  - /'
  fi
fi

# 2. Where the work stands: the top-level lines of the "Next" and "Waiting on" parts, five of each at most.
status="$src/docs/STATUS.md"
if [ -f "$status" ]; then
  for part in 'Next' 'Waiting on'; do
    lines=$(awk -v p="## $part" 'index($0, p) == 1 {on=1; next} /^## /{on=0} on' "$status" \
      | grep -E '^(- |[0-9]+\. )' | sed 's/\*\*//g' | head -n 5 | cut110)
    [ -n "$lines" ] || continue
    echo "brief: docs/STATUS.md, $part:"
    printf '%s\n' "$lines" | sed 's/^/  /'
  done
fi

# 5. The session docs (4.27): one line each, its name and its **For:** line, so the chat finds its own.
sessions=""
for f in "$src"/docs/sessions/*.md; do
  [ -f "$f" ] || continue
  [ "$(basename "$f")" = README.md ] && continue
  for_line=$(sed -n 's/^\*\*For:\*\*[[:space:]]*//p' "$f" | head -n 1)
  sessions="$sessions  - $(basename "$f" .md): $for_line
"
done
if [ -n "$sessions" ]; then
  echo "brief: session docs in docs/sessions/; read this chat's own first (ask the owner once if none fits, then write one):"
  printf '%s' "$sessions" | cut -c1-140
fi

# 4 first (it never exits early): the playbook changes since this project last looked.
seen=$(cd "$src" && git rev-parse --git-path playbook-seen 2>/dev/null)
now=$(sed -n 's/.*PLAYBOOK-VERSION:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$repo/ENGINEERING_PLAYBOOK.md" | head -n 1)
if [ -n "$seen" ] && [ -n "$now" ]; then
  case "$seen" in /*) ;; *) seen="$src/$seen" ;; esac
  last=$(cat "$seen" 2>/dev/null)
  # First run: the version of this project's own copy, which the sync after this script has not yet replaced.
  [ -n "$last" ] || last=$(sed -n 's/.*PLAYBOOK-VERSION:[[:space:]]*\([^[:space:]]*\).*/\1/p' \
    "$src/ENGINEERING_PLAYBOOK.md" 2>/dev/null | head -n 1)
  if [ -n "$last" ] && [ "$last" != "$now" ]; then
    echo "brief: the playbook moved from $last to $now since this project's last session. Work from the new"
    echo "  rules, and act now on any that ask this project for something (CHANGELOG.md in _playbook has the full text):"
    awk -v v="- $last " 'index($0, v) == 1 {exit} /^- [0-9]+\.[0-9]+\.[0-9]+ / {print; n++} n == 10 {exit}' \
      "$repo/CHANGELOG.md" | cut -c1-160 | sed 's/^/  /'
  fi
  printf '%s\n' "$now" > "$seen"
fi

# 3. The keys, by file name only.
keys="$(dirname "$repo")/_keys"
[ -d "$keys/.git" ] || exit 0
if [ -z "$(git -C "$keys" status --porcelain 2>/dev/null)" ]; then
  [ -f "$src/.env.local" ] && export KEYS_ENV="$src/.env.local"
  GIT_TERMINAL_PROMPT=0 git -C "$keys" pull -q --ff-only 2>/dev/null \
    || echo "brief: _keys could not be brought up to date from GitHub (no KEYS_PUSH_TOKEN in .env.local?); compare with care (4.44)."
fi
said=""
for f in "$src"/.env.* "$keys/$project"/.env.*; do
  [ -f "$f" ] || continue
  name=$(basename "$f")
  [ "$name" = .env.example ] && continue
  case " $said " in *" $name "*) continue ;; esac
  said="$said $name"
  here="$src/$name"; there="$keys/$project/$name"
  if [ ! -f "$there" ]; then echo "brief: keys: $name is not in _keys/$project; push it there (keys.sh push, 4.44)."
  elif [ ! -f "$here" ]; then echo "brief: keys: $name is only in _keys/$project; bring it here (keys.sh pull, 4.44)."
  elif ! cmp -s "$here" "$there"; then
    if [ "$here" -nt "$there" ]; then newer="this project's"; else newer="the _keys"; fi
    echo "brief: keys: $name differs from _keys/$project; $newer copy is newer. Copy the newer across (4.44)."
  fi
done
exit 0
