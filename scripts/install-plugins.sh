#!/bin/sh
# Turns on, for this computer, the Anthropic plugins every project uses (playbook 4.46).
# Copies extraKnownMarketplaces and enabledPlugins from templates/settings.json into the
# owner's own ~/.claude/settings.json, so Claude Code fetches them. Keeps every other setting,
# keeps a plugin the owner set to false, and writes a backup first.
#
#
# Usage:
#   sh install-plugins.sh           merge, then report what changed
#   sh install-plugins.sh --check   report what is missing, change nothing

set -eu
here=$(cd "$(dirname "$0")" && pwd)
template="$(dirname "$here")/templates/settings.json"
user="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json"
check=0
[ "${1:-}" = "--check" ] && check=1

python3 -I - "$template" "$user" "$check" <<'PY'
import json, os, shutil, sys
template, user, check = sys.argv[1], sys.argv[2], sys.argv[3] == "1"
t = json.load(open(template, encoding="utf-8"))
u = json.load(open(user, encoding="utf-8")) if os.path.exists(user) else {}
changes = []
for name, entry in t.get("extraKnownMarketplaces", {}).items():
    have = u.setdefault("extraKnownMarketplaces", {})
    if have.get(name) != entry:
        have[name] = entry
        changes.append(f"marketplace {name}")
for plugin, on in t.get("enabledPlugins", {}).items():
    have = u.setdefault("enabledPlugins", {})
    if plugin not in have:
        have[plugin] = on
        changes.append(f"plugin {plugin}")
if not changes:
    print("plugins: all present"); sys.exit(0)
for c in changes:
    print(("missing " if check else "added ") + c)
if check:
    sys.exit(1)
os.makedirs(os.path.dirname(user), exist_ok=True)
if os.path.exists(user):
    shutil.copy2(user, user + ".bak")
with open(user, "w", encoding="utf-8") as f:
    json.dump(u, f, indent=2); f.write("\n")
print(f"plugins: {len(changes)} change(s) written to {user} (backup beside it). Start a new session to load them.")
PY
