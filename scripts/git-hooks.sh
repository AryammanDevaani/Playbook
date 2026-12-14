#!/bin/sh
# Turns on the playbook's git hooks (scripts/git-hooks/) in the project this session opened, by pointing
# Git's core.hooksPath at them. Run by hub.sh at session start; quiet once they are on. The hooks stop a
# secret being committed, a commit message breaking 4.36, and a push that directive 11 forbids.
# A project with hooks of its own is left alone and named, so nothing of its own is switched off.
#

repo=$(cd "$(dirname "$0")/.." && pwd)
src=${CLAUDE_PROJECT_DIR:-$PWD}
[ "$(basename "$src")" = "_playbook" ] && exit 0
git -C "$src" rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

want="$repo/scripts/git-hooks"
now=$(git -C "$src" config --get core.hooksPath)
[ "$now" = "$want" ] && exit 0
if [ -n "$now" ]; then
  echo "git-hooks: this project already uses its own hooks ($now), so the playbook's are off. Tell the owner."
  exit 0
fi
own=$(cd "$src" && ls "$(git rev-parse --git-path hooks)" 2>/dev/null | grep -v '\.sample$' | tr '\n' ' ')
if [ -n "$own" ]; then
  echo "git-hooks: this project has hooks of its own in .git/hooks ($own), so the playbook's are off. Tell the owner."
  exit 0
fi
git -C "$src" config core.hooksPath "$want" && echo "git-hooks: the playbook's git hooks are now on in this project (secrets, commit messages, pushes)."
exit 0
