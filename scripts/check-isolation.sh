#!/bin/sh
# Verifies Firebase project isolation across the projects listed in firebase-projects.txt.
#
#
# Checks, per project on this computer:
#   1. .firebaserc “default” equals the project’s registered Firebase ID
#   2. no other project’s Firebase ID appears in this project’s files
#      (source, config, rules, docs; never .env* files, key files, node_modules, .next or .git)
#
# Usage:
#   sh check-isolation.sh            print a full report
#   sh check-isolation.sh --quiet    print only problems (session-start hook); always exits 0 so a session is never blocked
#   sh check-isolation.sh --strict   exit 1 when there is a problem (for manual or CI use)
#
# A project folder not on this computer is skipped and named in the full report only: not every
# computer holds every project. Never reads secret files.

set -eu
quiet=0; strict=0
for arg in "$@"; do
  case "$arg" in
    --quiet|-Quiet) quiet=1 ;;
    --strict|-Strict) strict=1 ;;
  esac
done

repo=$(cd "$(dirname "$0")/.." && pwd)   # _playbook; this script sits in its scripts folder
root=$(dirname "$repo")
reg="$repo/owner/firebase-projects.txt"
[ -f "$reg" ] || { echo "Registry not found: $reg" >&2; exit 1; }

# The registry as plain “name=id” lines, comments and blanks removed.
entries=$(tr -d '\r' < "$reg" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | grep -v '^#' | grep '=' || true)

problems=""
skipped=""
checked=0
add() { problems="$problems
  $1"; }

for entry in $entries; do
  name=${entry%%=*}; expected=${entry#*=}
  dir="$root/$name"
  if [ ! -d "$dir" ]; then skipped="$skipped $name"; continue; fi
  checked=$((checked + 1))

  rc="$dir/.firebaserc"
  if [ ! -f "$rc" ]; then
    add "[$name] .firebaserc is missing (expected default project '$expected')"
  else
    actual=$(sed -n 's/.*"default"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$rc" | head -n 1)
    [ "$actual" = "$expected" ] || add "[$name] .firebaserc default is '$actual' but this project may only use '$expected'"
  fi

  for other in $entries; do
    owner=${other%%=*}; id=${other#*=}
    [ "$owner" = "$name" ] && continue
    hits=$(grep -rIlF "$id" "$dir" \
      --exclude-dir=node_modules --exclude-dir=.next --exclude-dir=.git --exclude-dir=.vercel \
      --exclude-dir=.netlify --exclude-dir=coverage \
      --exclude='.env*' --exclude='*tsbuildinfo*' --exclude=package-lock.json --exclude='*adminsdk*' --exclude='*.pem' \
      --include='*.ts' --include='*.tsx' --include='*.js' --include='*.mjs' --include='*.cjs' --include='*.json' \
      --include='*.md' --include='*.rules' --include='*.toml' --include='*.sh' --include='*.txt' \
      --include='*.yml' --include='*.yaml' --include='*.html' 2>/dev/null || true)
    # One path per line, read whole: folder names may hold spaces (“My Projects”).
    while IFS= read -r h; do
      [ -n "$h" ] && add "[$name] mentions '$id' (belongs to $owner) in ${h#"$dir"/}"
    done <<EOF
$hits
EOF
  done
done

if [ -n "$problems" ]; then
  echo "FIREBASE ISOLATION PROBLEM: each project may only use its own Firebase project.$problems"
  echo "Stop and tell the owner before running any Firebase command. Registry: _playbook/owner/firebase-projects.txt"
  [ "$strict" -eq 1 ] && exit 1
elif [ "$quiet" -eq 0 ]; then
  echo "Firebase isolation OK ($checked project(s) on this computer):"
  for entry in $entries; do echo "  ${entry%%=*} -> ${entry#*=}"; done
  [ -n "$skipped" ] && echo "Not on this computer, skipped:$skipped"
fi
exit 0
