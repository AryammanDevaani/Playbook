# Your private folder

Everything in `owner/` belongs to your own setup: your projects, your hub and the words that identify you. If you ever share your playbook, share only the files outside this folder (playbook section 8). Nothing here is ever a secret: keys live only in your keys repository (4.44).

| File or folder | Holds |
|---|---|
| `hub/` | The link between Claude chat and Claude Code: each project’s status, requests, features across projects, ideas (4.57; start with `hub/README.md`) |
| `projects.txt` | The project folders that receive the playbook copy (read by `scripts/sync-playbook`) |
| `personal-words.txt` | Your names, accounts, domains and Firebase IDs, refused in every general file by `scripts/check-playbook` |
| `firebase-projects.txt` | Each project’s one Firebase project (read by `scripts/check-isolation`, directive 13) |
| `EXAMPLES.md` | Which project holds the working example of each rule (section 8) |
