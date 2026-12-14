# Playbook

Rules, checks and tools that make an AI coding agent build every one of your projects the same careful way. For a Mac.

## Start

Open your AI coding agent (Claude Code, Codex, Cursor or another) in the folder that holds your projects and say:

> Read https://github.com/AryammanDevaani/Playbook and set it up for my projects.

That is all you do. Your agent follows “For the agent” below and asks you only what it cannot decide itself.

## For the agent

Set the playbook up in this order. Tell the owner what you understood first, and wait for their yes before changing anything (directive 4). Whichever agent you are, the rules are the same; where a step names Claude Code, use your own tool’s equivalent.

1. **Their private copy.** Clone this repository into a folder named `_playbook`, beside the owner’s projects, and make it a private repository of their own with fresh history. Never push their copy to this repository: their `owner/` folder will hold their private details.
2. **Their details,** asked once, written only in `owner/`:
   - their project folders in `owner/projects.txt`, and each project’s Firebase ID in `owner/firebase-projects.txt` if they use Firebase
   - their name, accounts and domains in `owner/personal-words.txt`
   - one folder per project in `owner/hub/projects/`, in place of the example project
3. **Their choices.** Read section 3 (the stack) and 4.12 (conventions) of `ENGINEERING_PLAYBOOK.md` with the owner, and change what they want different: hosts, payment provider, fonts, house style.
4. **Each project.** Run `sh _playbook/scripts/setup-project.sh <project folder>` (add `--firebase <id>` if it uses Firebase). It is safe on an existing project: it adds only what is missing (`CLAUDE.md`, `.claude/settings.json`, the `docs/` set, the playbook pointer in `AGENTS.md`) and copies the playbook in. Then fill `docs/PROJECT_PROFILE.md` from the code, run `sh ../_playbook/scripts/check-setup.sh` in the project and fix what it names. A brand-new project follows section 6 in `playbook/new-project.md`.
5. **The hub,** if the owner wants to work from a phone. Install the Claude GitHub App on their `_playbook` repository only; then, in the Claude app, they open Claude Code on `_playbook`. That session follows `owner/hub/README.md`. The full rule is 4.57 in `playbook/hub.md`.
6. **Check:** `sh scripts/check-playbook.sh` in `_playbook` passes, and `check-setup` passes in every project.

**Every session after that.** In Claude Code the session hooks do it all: sync the playbook, turn on the git hooks, print a short brief and list the hub’s requests. Any other agent reads `AGENTS.md`, whose playbook pointer tells it to run `sh ../_playbook/scripts/session-start.sh` at the start of a session and `sh ../_playbook/scripts/notes-copy.sh` before it ends. The git hooks hold for every agent; the deny rules in `.claude/settings.json` hold only in Claude Code.

## Updating

To take in later improvements, say to your agent:

> Check https://github.com/AryammanDevaani/Playbook for updates to my playbook.

The agent compares the public `CHANGELOG.md` with the version in your `ENGINEERING_PLAYBOOK.md`, lists what changed since then in plain words, and on your yes brings each change into your `_playbook`, keeping every choice you made (section 3, 4.12) and never touching `owner/`. Then it runs `check-playbook`, bumps your version and notes the update in your changelog.

## What is in it

- **The rules:** how to work, the prime directives, one project per boundary, the stack, the definition of done, and 20 topic files: pages and design, SEO and AI search, speed, security, keys and GitHub, shops, APIs, data and operations, testing, phone apps, desktop and command-line tools, AI features, games and more.
- **Checks, not only words:** git hooks that refuse a staged secret, a bad commit message, a force push or an early release; Claude Code deny rules; a code scan and a built-page audit in plain JavaScript with no packages; a setup check for every project.
- **Session scripts:** at every session start, each project gets the latest playbook, a brief (its top problems, what is next, what changed in the playbook) and its open requests.
- **The hub:** one folder that Claude chat on a phone and Claude Code in each project both read and write. Ideas become requests, projects report their status back, and work across projects is planned in one file.
- **Features and tricks:** every feature built, written in general form so the next project builds it faster (`playbook/features.md`), and the host, key and search tricks learnt along the way.

## What is where

| Path | Holds |
|---|---|
| `ENGINEERING_PLAYBOOK.md` | The core, read in every session: how to work, the prime directives, the stack, the definition of done, the document system, how the playbook is kept (section 8). Its index says which topic file to read for each task |
| `playbook/` | One topic file per subject, read only when a task needs it |
| `templates/` | What every project starts with: `CLAUDE.md`, `.claude/settings.json`, the `docs/` set, and the shared scan and page audit in `scripts/` |
| `scripts/` | Sync the playbook into projects, the session brief, the hub at session start, the notes copy, the git hooks, the setup check, Firebase isolation, keys, plugins, project setup, and the playbook’s own check |
| `owner/` | The owner’s private folder: project list, hub, personal words. Ships with one made-up project to replace |
| `CLAUDE.md` | Read first by any Claude Code session opened on `_playbook`: the phone chat, or a session changing the playbook |
| `CHANGELOG.md` | Every change to the rules, newest first |
| `LICENSE` | The MIT licence |
| `.gitattributes`, `.gitignore` | Line endings, and files Git ignores (including `temp/`, working files on one computer, 4.22) |

## Keep it

- Change a rule only in `_playbook`, never in a project’s copy; every project picks it up at its next session.
- Before every commit: `sh scripts/check-playbook.sh`.
- A rule a machine can test becomes a check, not only words (section 8).
- Never make your own `_playbook` public: `owner/` and its history hold your private details.

## Licence

MIT. See `LICENSE`.
