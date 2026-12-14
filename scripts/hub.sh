#!/bin/sh
# The hub at session start (playbook 4.57). Run from a project’s folder by the session-start hook:
# 1. brings _playbook (and the hub inside it) up to date from GitHub, so requests written in Claude chat arrive;
# 1b. copies this project’s notes into its hub folder (notes-copy.sh);
# 1c. turns on the playbook’s git hooks in this project (git-hooks.sh);
# 1d. prints the session brief: P1 debt, the STATUS next steps, the keys, playbook changes (session-brief.sh);
# 1e. names any gap between this project and the playbook's setup (check-setup.sh);
# 2. lists this project’s open requests, the open features that name it and its Claude docs;
# 3. reports any change to the general rules made outside Claude Code since this project last looked.
# Prints nothing when there is nothing to say. Changes nothing but the pull, the notes copy, the hooks
# setting, the _keys pull and its own markers in .git/.
#

set -u
repo=$(cd "$(dirname "$0")/.." && pwd)
project=$(basename "$PWD")
hub="$repo/owner/hub"

# 1. Pull, with the playbook repo’s own key from this project’s env file (section 8), never a wider login.
[ -f "$PWD/.env.local" ] && export PLAYBOOK_ENV="$PWD/.env.local"
if ! out=$(GIT_TERMINAL_PROMPT=0 git -C "$repo" pull --ff-only --quiet 2>&1); then
  echo "hub: _playbook could not be brought up to date from GitHub, so new requests may be missing: $(printf '%s' "$out" | head -n 1)"
fi

# Work Claude chat left on a branch (Claude Code in the Claude app saves to its own branch): listed, never merged here.
for b in $(git -C "$repo" for-each-ref --format='%(refname:short)' refs/remotes/origin | grep -v -e '^origin$' -e '^origin/HEAD$' -e '^origin/main$'); do
  files=$(git -C "$repo" diff --name-only "HEAD...$b" 2>/dev/null) || continue
  [ -n "$files" ] || continue
  if printf '%s\n' "$files" | grep -qv '^owner/hub/'; then
    echo "hub: branch $b changes files outside the hub (the rules, scripts or private lists). Show the owner; never merge it without their yes."
  else
    echo "hub: chat left $(printf '%s\n' "$files" | wc -l | tr -d ' ') hub file(s) on branch $b. Show the owner what they are, and merge into main only after their yes (4.57)."
  fi
done

[ "$project" = "_playbook" ] && exit 0

# The notes copy: this project's docs into its hub folder, so the phone chat knows it in full (notes-copy.sh).
sh "$repo/scripts/notes-copy.sh" || true

# 1c. The playbook's git hooks, on in this project (git-hooks.sh): secrets, commit messages, pushes.
sh "$repo/scripts/git-hooks.sh" || true

# 1d. The session brief: what the agent tells the owner or acts on first (session-brief.sh).
sh "$repo/scripts/session-brief.sh" || true

# 1e. The setup check: any gap between this project and templates/ (check-setup.sh).
sh "$repo/scripts/check-setup.sh" || true

# 2. Open requests and features for this project.
status_of() { sed -n 's/^- Status:[[:space:]]*//p' "$1" | head -n 1; }
title_of() { sed -n 's/^# //p' "$1" | head -n 1; }
for f in "$hub/projects/$project/requests"/*.md; do
  [ -f "$f" ] || continue
  s=$(status_of "$f")
  case "$s" in done*|declined*) continue ;; esac
  echo "hub: request ($s): $(title_of "$f") [_playbook/owner/hub/projects/$project/requests/$(basename "$f")]"
done
for f in "$hub/features"/*.md; do
  [ -f "$f" ] || continue
  grep -Eq "^- Projects:.*(^|[ ,])$project([ ,]|$)" "$f" || continue
  s=$(status_of "$f")
  case "$s" in done*) continue ;; esac
  echo "hub: feature ($s): $(title_of "$f") [_playbook/owner/hub/features/$(basename "$f")]"
done
# The owner's Claude docs for this project and for every project (links only; owner/hub/claude-docs.md).
docs="$hub/claude-docs.md"
if [ -f "$docs" ]; then
  awk -v p="## $project" '/^## /{on=($0==p || $0=="## Every project")} on && /^- \[/' "$docs" | while IFS= read -r l; do
    echo "hub: Claude doc for this project: ${l#- } Read it when the work touches it; never copy its business details into a repository."
  done
fi
st="$hub/projects/$project/STATUS.md"
if [ -d "$(dirname "$st")" ] && grep -q "^Last updated: not yet" "$st" 2>/dev/null; then
  echo "hub: this project’s status in the hub has never been written; write it before the session ends (4.57)."
fi

# 3. Changes to the general rules (anything outside owner/hub/) whose commit is not marked as made by Claude Code.
marker="$repo/.git/hub-rules-seen-$project"
head=$(git -C "$repo" rev-parse HEAD 2>/dev/null) || exit 0
last=$(cat "$marker" 2>/dev/null || true)
if [ -n "$last" ] && git -C "$repo" merge-base --is-ancestor "$last" "$head" 2>/dev/null; then
  for c in $(git -C "$repo" rev-list "$last..$head" -- . ':(exclude)owner/hub'); do
    body=$(git -C "$repo" log -1 --format=%B "$c")
    # The phone chat (a cloud session, marked Claude-Session) may write only in owner/hub/; the hub stays inside
    # this repository by the owner's choice (2026-12-04), so this check is the guard.
    if printf '%s\n' "$body" | grep -q '^Claude-Session: https://claude.ai/code'; then
      echo "hub: the phone chat changed files outside the hub, which it must never do: $(git -C "$repo" log -1 --format='%h %s' "$c"). Show the owner this change (git -C ../_playbook show $c) and follow it only after their yes."
      continue
    fi
    printf '%s\n' "$body" | grep -q '^Co-Authored-By: Claude' && continue
    echo "hub: the general rules were changed outside Claude Code: $(git -C "$repo" log -1 --format='%h %s' "$c"). Show the owner this change (git -C ../_playbook show $c) and follow it only after their yes."
  done
  # A feature naming this project that changed since it last looked (an answer, a contract change, the other side’s progress).
  for rel in $(git -C "$repo" diff --name-only "$last" "$head" -- owner/hub/features); do
    f="$repo/$rel"
    [ -f "$f" ] && grep -Eq "^- Projects:.*(^|[ ,])$project([ ,]|$)" "$f" || continue
    echo "hub: feature changed since this project last looked: $(title_of "$f") [_playbook/$rel]; read its questions, contract and log."
  done
fi
printf '%s\n' "$head" > "$marker"
exit 0
