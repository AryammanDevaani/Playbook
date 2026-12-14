#!/bin/sh
# Carries one project’s env files between the project and the owner’s private keys repo (`_keys`, beside the
# projects: one folder per project, named like the project’s folder; read and written only with the owner’s own
# GitHub login, never with a project’s push key). One command each way, so a second computer is set up without a
# key being opened, pasted or retyped (playbook 4.44, “Keys across computers”). The Mac and Linux half of a pair:
#
# Nothing here prints a value: only file names, and the names of settings a file still leaves empty.
#
# Usage, from anywhere:
#   sh _playbook/scripts/keys.sh pull <project>   copy _keys/<project>/.env.* into <project>/ (replacing what is there),
#                                         then list the names in <project>/.env.example that .env.local leaves empty
#   sh _playbook/scripts/keys.sh push <project>   copy <project>/.env.* into _keys/<project>/, for the owner to commit and
#                                         push in GitHub Desktop; warns if git would ignore a file there
#
# <project> is the folder name beside _playbook. `.env.example` is never copied: it is committed in the project.
# A file only ever moves between a project and its own folder in _keys, never across projects (playbook section 2).

set -eu
mode=${1:-}
project=${2:-}
root=$(cd "$(dirname "$0")/../.." && pwd)   # the folder holding _playbook and the projects
keys="$root/_keys"

case "$mode" in
  pull|push) ;;
  *) echo "Usage: sh _playbook/scripts/keys.sh pull|push <project>" >&2; exit 2 ;;
esac
case "$project" in
  ''|*/*|.|..) echo "Name the project folder, as it stands beside _playbook." >&2; exit 2 ;;
esac
[ -d "$keys/.git" ] || { echo "The keys repo is not on this computer. Clone _keys beside the projects (GitHub Desktop: File, Clone repository)." >&2; exit 1; }
[ -d "$root/$project" ] || { echo "No project folder named $project beside _playbook." >&2; exit 1; }

if [ "$mode" = pull ]; then from="$keys/$project"; to="$root/$project"; else from="$root/$project"; to="$keys/$project"; fi
[ -d "$from" ] || { echo "Nothing to copy: $from does not exist yet." >&2; exit 1; }
mkdir -p "$to"

copied=0
for file in "$from"/.env.*; do
  [ -f "$file" ] || continue
  name=$(basename "$file")
  if [ "$name" = .env.example ]; then continue; fi
  target="$to/$name"
  if [ -f "$target" ] && cmp -s "$file" "$target"; then echo "$name unchanged"; continue; fi
  if [ -f "$target" ]; then state=replaced; else state=added; fi
  # A byte copy, so a private key written on one line with its `\n` marks arrives exactly as it was.
  cp "$file" "$target"
  chmod 600 "$target"
  copied=$((copied + 1))
  echo "$name $state"
  # A rule that ignores env files would leave the copy out of every commit, and the other computer would never see it.
  if [ "$mode" = push ] && git -C "$keys" check-ignore -q "$project/$name"; then
    echo "WARNING: git ignores $project/$name in _keys, so it would never be committed. Remove the rule that ignores it." >&2
  fi
done

if [ "$mode" = pull ]; then
  echo "$copied file(s) copied into $project."
  # Which settings the project still lacks, by name: the names come from .env.example, and the check is only whether
  # .env.local has a non-empty line for each. No value is read out.
  example="$to/.env.example"
  if [ -f "$example" ]; then
    empty=""
    for name in $(sed -n 's/^\([A-Z][A-Z0-9_]*\)=.*/\1/p' "$example"); do
      if [ ! -f "$to/.env.local" ] || ! grep -q "^$name=[^[:space:]]" "$to/.env.local"; then empty="$empty $name"; fi
    done
    if [ -n "$empty" ]; then echo "Still empty in .env.local:$empty"; else echo "Every name in .env.example has a value in .env.local."; fi
  fi
else
  echo "$copied file(s) copied into _keys/$project. Commit and push _keys (the agent does on every “push”, playbook 0.1)."
fi
