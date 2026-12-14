#!/bin/sh
# Copies the master playbook into every project listed in projects.txt: the core, ENGINEERING_PLAYBOOK.md,
# and the topic files in playbook/. A topic file the master no longer has is removed from the copy.
#
#
# Usage:
#   sh sync-playbook.sh            copy the master into each project (overwrites differing copies)
#   sh sync-playbook.sh --check    report which copies differ, change nothing
#   sh sync-playbook.sh --quiet    print only when something changed or went wrong (session-start hook)
#
# owner/projects.txt holds one folder name (relative to the parent of _playbook) or an absolute path per line.
# Lines starting with # are ignored. A folder not on this computer is skipped, since not every computer
# holds every project.

set -eu
check=0; quiet=0
for arg in "$@"; do
  case "$arg" in
    --check|-Check) check=1 ;;
    --quiet|-Quiet) quiet=1 ;;
  esac
done
say() { [ "$quiet" -eq 1 ] || printf '%s\n' "$1"; }

repo=$(cd "$(dirname "$0")/.." && pwd)   # _playbook; this script sits in its scripts folder
root=$(dirname "$repo")
master="$repo/ENGINEERING_PLAYBOOK.md"
list="$repo/owner/projects.txt"
topics="$repo/playbook"
[ -f "$master" ] || { echo "Master not found: $master" >&2; exit 1; }
[ -f "$list" ] || { echo "projects.txt not found: $list" >&2; exit 1; }
[ -d "$topics" ] || { echo "Topic folder not found: $topics" >&2; exit 1; }

version=$(sed -n 's/.*PLAYBOOK-VERSION:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$master" | head -n 1)
say "Master version $version"
drift=0

while IFS= read -r line || [ -n "$line" ]; do
  name=$(printf '%s' "$line" | tr -d '\r' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  case "$name" in ''|'#'*) continue ;; esac
  case "$name" in /*) dir="$name" ;; *) dir="$root/$name" ;; esac
  [ -d "$dir" ] || { say "$name skipped (not on this computer)"; continue; }

  # The state of one copy: "current", or the list of files that are missing, differ or are left over.
  changed=""
  cmp -s "$master" "$dir/ENGINEERING_PLAYBOOK.md" || changed="$changed ENGINEERING_PLAYBOOK.md"
  for f in "$topics"/*.md; do
    t="$dir/playbook/$(basename "$f")"
    cmp -s "$f" "$t" || changed="$changed playbook/$(basename "$f")"
  done
  if [ -d "$dir/playbook" ]; then
    for t in "$dir/playbook"/*.md; do
      [ -e "$t" ] || continue
      [ -f "$topics/$(basename "$t")" ] || changed="$changed playbook/$(basename "$t")(old)"
    done
  fi
  if [ -z "$changed" ]; then say "$name current"; continue; fi
  drift=$((drift + 1))
  if [ "$check" -eq 1 ]; then echo "$name DIFFERS:$changed"; continue; fi

  # A byte copy keeps the UTF-8 exactly as written, with no BOM added.
  cp "$master" "$dir/ENGINEERING_PLAYBOOK.md"
  mkdir -p "$dir/playbook"
  cp "$topics"/*.md "$dir/playbook/"
  for t in "$dir/playbook"/*.md; do
    [ -f "$topics/$(basename "$t")" ] || rm -f "$t"
  done
  echo "playbook $version: $name updated:$changed"
done < "$list"

if [ "$check" -eq 1 ] && [ "$drift" -gt 0 ]; then
  echo "$drift project(s) out of date. Run without --check to sync."
  exit 1
fi
exit 0
