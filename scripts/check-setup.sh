#!/bin/sh
# The setup check (playbook section 8, "Every project carries the full Claude Code setup"): compares a project
# with templates/ and the playbook's own rules, and names each gap in one line. Run by hub.sh at session start
# for the open project; `sh check-setup.sh --all` checks every project in owner/projects.txt on this computer.
# Read-only: it changes nothing, and it reads env files only to see that a name has a value, never the value.
# Prints nothing for a project with no gap.

repo=$(cd "$(dirname "$0")/.." && pwd)
root=$(dirname "$repo")
tpl="$repo/templates"
master=$(sed -n 's/.*PLAYBOOK-VERSION:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$repo/ENGINEERING_PLAYBOOK.md" | head -n 1)

trimmed() { tr -d '\r' < "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/,$//'; }

check() {
  d=$1; p=$(basename "$d"); gaps=""
  gap() { gaps="$gaps
  - $1"; }
  [ -d "$d/.git" ] || return 0

  # A games repository (4.55: no docs/ at the top, one docs/ per game) keeps its own CLAUDE.md shape.
  games=0; [ ! -d "$d/docs" ] && ls -d "$d"/*/docs >/dev/null 2>&1 && games=1

  # 1. CLAUDE.md: every line of the template, word for word; in a games repository, the two imports.
  if [ -f "$d/CLAUDE.md" ] && [ "$games" -eq 1 ]; then
    for l in '@AGENTS.md' '@ENGINEERING_PLAYBOOK.md'; do
      grep -qxF -- "$l" "$d/CLAUDE.md" || gap "CLAUDE.md does not import $l (4.55)"
    done
  elif [ -f "$d/CLAUDE.md" ]; then
    have=$(trimmed "$d/CLAUDE.md")
    n=0; first=""
    while IFS= read -r l; do
      [ -n "$l" ] || continue
      printf '%s\n' "$have" | grep -qxF -- "$l" && continue
      n=$((n + 1)); [ -n "$first" ] || first=$(printf '%s' "$l" | cut -c1-60)
    done <<T
$(trimmed "$tpl/CLAUDE.md")
T
    [ "$n" -eq 0 ] || gap "CLAUDE.md lacks $n line(s) of templates/CLAUDE.md or has older ones, from: $first"
  else
    gap "no CLAUDE.md (copy templates/CLAUDE.md)"
  fi

  # 2. .claude/settings.json: every hook command, marketplace, plugin and deny rule of the template.
  s="$d/.claude/settings.json"
  if [ -f "$s" ]; then
    have=$(trimmed "$s")
    n=0; first=""
    while IFS= read -r l; do
      case "$l" in *'"'*) ;; *) continue ;; esac
      case "$l" in *': {'|*': ['|*'": "github"'|*'"source": {'*) continue ;; esac
      alt=$(printf '%s' "$l" | sed 's/: true$/: false/')
      printf '%s\n' "$have" | grep -qxF -e "$l" -e "$alt" && continue
      n=$((n + 1)); [ -n "$first" ] || first=$(printf '%s' "$l" | cut -c1-70)
    done <<T
$(trimmed "$tpl/settings.json")
T
    [ "$n" -eq 0 ] || gap ".claude/settings.json lacks $n entr(ies) of templates/settings.json, from: $first"
  else
    gap "no .claude/settings.json (copy templates/settings.json)"
  fi
  git -C "$d" ls-files --error-unmatch .claude/settings.local.json >/dev/null 2>&1 \
    && gap ".claude/settings.local.json is committed; it is personal (untrack it)"

  # 3. AGENTS.md with the playbook pointer at its foot.
  if [ ! -f "$d/AGENTS.md" ]; then gap "no AGENTS.md"
  elif ! grep -q 'ENGINEERING_PLAYBOOK\.md' "$d/AGENTS.md"; then gap "AGENTS.md has no pointer to the playbook (setup-project adds it)"; fi

  # 4. The document set (section 7): docs/ at the top, or one docs/ per game in lowercase (4.55).
  if [ "$games" -eq 0 ]; then
    [ -d "$d/docs" ] || gap "no docs/ folder (section 7)"
    for f in "$tpl"/docs/*.md; do
      [ ! -d "$d/docs" ] || [ -f "$d/docs/$(basename "$f")" ] || gap "no docs/$(basename "$f") (section 7)"
    done
  else
    for g in "$d"/*/docs; do
      [ -d "$g" ] || continue
      game=$(dirname "$g")
      for f in CLAUDE.md CREDITS.md docs/README.md docs/product.md docs/project-profile.md docs/status.md docs/plan.md \
        docs/architecture.md docs/data-model.md docs/runbook.md docs/security.md docs/testing.md docs/decisions.md \
        docs/tech-debt.md; do
        [ -f "$game/$f" ] || gap "no $(basename "$game")/$f (4.55)"
      done
    done
  fi

  # 5. The playbook copy: current (checked with --all only: at session start the sync runs just after this)
  #    and committed.
  v=$(sed -n 's/.*PLAYBOOK-VERSION:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$d/ENGINEERING_PLAYBOOK.md" 2>/dev/null | head -n 1)
  [ "$all" -eq 0 ] || [ "$v" = "$master" ] || gap "playbook copy is ${v:-missing}, the master is $master (sync-playbook)"
  [ -z "$(git -C "$d" status --porcelain -- ENGINEERING_PLAYBOOK.md playbook 2>/dev/null)" ] \
    || gap "the synced playbook copy is not committed"

  # 6. Keys, by name only (4.44, 4.36, section 8).
  [ -f "$d/.env.example" ] || gap "no .env.example (4.44)"
  if [ -f "$d/.env.local" ]; then
    for k in GITHUB_PUSH_TOKEN PLAYBOOK_PUSH_TOKEN KEYS_PUSH_TOKEN; do
      grep -q "^$k=[^[:space:]]" "$d/.env.local" || gap "$k has no value in .env.local (4.36, 4.44, section 8)"
    done
  else
    gap "no .env.local (keys.sh pull, or the owner makes the keys: 4.44)"
  fi
  git -C "$d" check-ignore -q .env.local 2>/dev/null || gap ".env.local is not ignored by git (directive 2)"
  [ -d "$root/_keys/$p" ] || gap "no _keys/$p folder (keys.sh push, 4.44)"
  t=$(git -C "$d" ls-files | grep -E '(^|/)\.env($|\.)|adminsdk.*\.json$|service-account.*\.json$|\.pem$|\.p12$' \
    | grep -v '\.env\.example$' | tr '\n' ' ')
  [ -z "$t" ] || gap "secret-shaped files are committed: $t(directive 2)"

  # 7. A JavaScript project keeps the playbook scan, unchanged, in its check command (4.20).
  if [ -f "$d/package.json" ]; then
    if [ ! -f "$d/scripts/playbook-scan.mjs" ]; then gap "no scripts/playbook-scan.mjs (copy templates/scripts/, 4.20)"
    elif ! cmp -s "$tpl/scripts/playbook-scan.mjs" "$d/scripts/playbook-scan.mjs"; then gap "scripts/playbook-scan.mjs differs from templates/scripts/ (copy it again, 4.20)"; fi
    grep -q 'playbook-scan' "$d/package.json" || gap "package.json's check does not run scripts/playbook-scan.mjs (4.20)"
    if [ ! -f "$d/scripts/playbook-page-audit.mjs" ]; then gap "no scripts/playbook-page-audit.mjs (copy templates/scripts/, 4.26)"
    elif ! cmp -s "$tpl/scripts/playbook-page-audit.mjs" "$d/scripts/playbook-page-audit.mjs"; then gap "scripts/playbook-page-audit.mjs differs from templates/scripts/ (copy it again, 4.26)"; fi
  fi

  # 8. Pushing and the git hooks (4.36, section 8).
  [ -f "$d/.git/push-key.sh" ] || gap "no .git/push-key.sh, so this repo cannot push with its own key (4.36)"
  [ "$(git -C "$d" config --get core.hooksPath)" = "$repo/scripts/git-hooks" ] \
    || gap "the playbook's git hooks are off (git-hooks.sh turns them on at session start)"

  [ -z "$gaps" ] || printf 'setup: %s differs from the playbook setup:%s\n' "$p" "$gaps"
}

all=0; [ "${1:-}" = "--all" ] && all=1
if [ "$all" -eq 1 ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    name=$(printf '%s' "$line" | tr -d '\r' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    case "$name" in ''|'#'*) continue ;; /*) dir=$name ;; *) dir="$root/$name" ;; esac
    [ -d "$dir" ] && check "$dir"
  done < "$repo/owner/projects.txt"
else
  src=${CLAUDE_PROJECT_DIR:-$PWD}
  [ "$(basename "$src")" = "_playbook" ] || check "$src"
fi
exit 0
