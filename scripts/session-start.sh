#!/bin/sh
# The session-start hook: brings the playbook and its hub up to date and lists this project’s hub requests
# (4.57), syncs the playbook copies, then checks Firebase isolation, all quietly.

here=$(cd "$(dirname "$0")" && pwd)
sh "$here/hub.sh" || true
sh "$here/sync-playbook.sh" --quiet || true
sh "$here/check-isolation.sh" --quiet || true
exit 0
