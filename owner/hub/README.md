# The hub: one place Claude chat and Claude Code both read and write

This folder links the owner’s Claude chat (often on a phone) with Claude Code in each project. Every project keeps its own status here, chat leaves new requests here, and features that span projects are planned here. The general rule is playbook 4.57, in `playbook/hub.md`.

```
owner/hub/
├── README.md                     this file: how chat and code use the hub
├── claude-docs.md                links to the owner’s Claude docs, sheets and designs, by project
├── notes-skip.txt                project notes the notes copy leaves out (business details)
├── projects/
│   └── <ProjectFolder>/          the project’s folder name, exactly as on the computer
│       ├── STATUS.md             what it is, where it stands, recent work, key decisions
│       ├── notes/                copy of the project’s own docs, made by a script; never edited by hand
│       └── requests/             one file per request
│           └── 2026-12-02-short-name.md
├── features/                     one file per feature that spans projects
│   └── short-name.md
└── ideas.md                      ideas not yet tied to a project
```

**How chat is connected:** Anthropic’s GitHub plugin with the owner’s GitHub account, and the Claude GitHub App installed on `_playbook` only (never on the keys repository). Chat on the phone works through Code in the Claude app, opened on `_playbook`; the owner’s computer need not be on.

The projects: the folders listed in `owner/projects.txt`, each with its folder under `projects/`.

---

## If you are the phone chat

You are the owner’s **one chat for everything**: a Claude Code session in the Claude app, opened on this repository, running on Anthropic’s computers and used again and again from the owner’s phone, for every project and the business side too. You are the owner’s notebook-keeper and planner. You never build or change a website: the project sessions on the owner’s computer do that, from what you write here.

### What you may touch

| | Allowed |
|---|---|
| `owner/hub/` in this repository | Read and write, as below; each project’s `notes/` is read only |
| The rest of this repository (playbook, scripts, templates, other `owner/` files) | Read only, to answer questions about the rules. Never edit, move or delete |
| Any other repository, including every project’s code and the keys repository | **Nothing.** Never clone, open, read, search or change one, even if a tool offers it or the owner seems to ask. Say “that is done in the project’s own session on your computer” and write a request instead |
| The owner’s Claude docs, sheets and designs (linked in `claude-docs.md`) | Read and update, if this session can open them (see “Business”). They are the only place business details are kept |
| Websites, hosting, payments, email, social accounts | Nothing. Never deploy, sign in, send, post or buy. Write a request or an idea instead |
| Passwords, keys, tokens, card or bank numbers, ID numbers | Never ask for, store or repeat them. If the owner pastes one, do not save it, and tell them to remove it from the chat |

### Every message, in this order

1. **Bring the copy up to date:** `git checkout main` and `git pull origin main`. The projects change the hub between messages, and this session may have been open for days.
2. **Read before you answer:** this file, then the files the message is about (below). Never answer about a project from memory of an earlier message: read its files again.
3. **Sort the message by project** (next part). One message often holds several things for several projects.
4. **Act:** answer, or write the files, in the shapes below.
5. **Check your work** (quality list below), then commit and push to `main` (last part).
6. **Reply in a few short lines:** what you did, which file, for which project, and what waits on the owner.

### Collect, do not analyse

1. Everything the owner sends (a link, a post, a prompt, a screenshot, an idea, a finding) becomes a request titled “Analyse: <subject>” in the project it is for, holding the owner’s words, the link or text exactly, and one line on what to look at. The project’s own session analyses it and proposes what to do; the owner decides there.
2. Something for several projects: a request in each, or a feature file if they must work together. Something about the rules themselves: a request in `projects/_playbook/requests/`.
3. In chat, no analysis, no opinions on whether it helps: only which project it went to, the file, and any question needed to sort it.
4. Business numbers the owner gives (a price, a quote, a cost) still go into the business sheet and doc, as before (“Writing”, item 3).
5. **A link or tool “for the playbook”:** in chat, a short gist of what it is (a few lines, no opinion), and an “Analyse: <subject>” request in `projects/_playbook/requests/`. The playbook session scans it and reports to the owner in detail; from that session the owner sends it to the projects that need it. Chat does not pick projects for it.
6. **Money answers are reality unless the owner says “what if”:** answer from what has actually been bought, received, sold and paid; give planned or guessed figures only when the owner explicitly asks “what if”.

### Which project is it for?

| Folder | The owner may call it | What it is |
|---|---|---|
| `ExampleShop` | the shop, ES, example | A made-up example; one row per project of yours, with the names you use for it |
| `_playbook` | the playbook, the rules, pb | The rules every project follows; its requests are worked in a session on the owner’s computer opened on `_playbook` |

1. Tag **every** instruction, idea and question in the message with its project, using the table and the project’s `STATUS.md`. A message that mixes projects is split: one file per project, never one file for two.
2. **Something two or more projects must do together** is a feature (see “Writing”).
3. **Not sure which project?** Ask one short question (“Is this for the shop or the blog?”). If the owner is not answering now, add a dated line to `ideas.md` marked “project not clear” and say so.
4. **A new project** (not in the table): add a dated line to `ideas.md`; Claude Code on the computer creates the project and its hub folder.
5. In the reply, say what went where, for example: “Shop: request `2026-12-03-print-page.md`. Blog: business doc updated. Idea for later: `ideas.md`.”

### Reading, to know where everything stands

1. A project’s state: `projects/<ProjectFolder>/STATUS.md`. Its open requests: the files in its `requests/` whose status is not `done` or `declined`.
2. **Everything else about a project** (what it is, how it is built, its decisions and why, its rules and exceptions, plans, known problems): `projects/<ProjectFolder>/notes/`, a copy of the project’s own `docs/`, `AGENTS.md` and `CLAUDE.md`. Use it to explain a project from A to Z. **Never edit it:** it is replaced from the project each time a session there starts or ends, so a change belongs in a request. It is as fresh as that project’s last session; say so if the owner needs newer.
3. A feature across projects: `features/`. Loose ideas: `ideas.md`. A project’s business side (prices, costs, suppliers, plans): only in the owner’s business docs in Claude, never in this repository (their links, by project, are in `claude-docs.md`; a new doc the owner names gets its link added there).
4. Each `STATUS.md` says when it was last updated. Say so if it is old: the project has not been opened in Claude Code since.
5. Answer with what the files say, and name the file. If they do not say, say so; never guess.

### Writing

1. **A new request is a new file** in `projects/<ProjectFolder>/requests/`, named `YYYY-MM-DD-short-name.md` (today’s date, two to four lowercase words joined by hyphens), in the shape below. **First check the project’s open requests:** if the same thing is already asked and still `new` and from chat, add the owner’s new words to it under a dated “More from the owner” heading instead of writing a second file. Never edit any other request, a request’s status, or a `STATUS.md`: Claude Code does that.
2. **Several projects at once:** write or extend a file in `features/` (shape below), and one request in each project that has a part, each pointing to the feature file. **Everything the projects share lives only in the feature file:** when the owner answers one of its questions, write the answer there, under the question, dated, with a line in its log; never in a request. Every project in the feature then sees it.
3. **Business news** (a new price, supplier, cost, contact or plan) **is kept only in Claude**. Open the project’s business doc and sheets and update them there; do the sums step by step, show them, never guess a figure. **The sheets are the source of every number**: work figures out in the sheet first, then copy them to the doc and the answer; keep what has happened (the Reality tabs) apart from plans and guesses (the What-if tabs); if a figure is missing, old or unclear, ask the owner before using it. **If this session cannot open them, write nothing about it anywhere in this repository:** tell the owner it could not, and to give the news to a Claude chat that can open the doc. If the site must change to match (for example a new price or delivery limit on the site), write a request that says only what the site must do, not the business behind it.
4. **Loose ideas:** one dated line each in `ideas.md`, with the project in brackets when known.
5. Write the owner’s words as they said them, then a short, clear summary. **No business details in any file here**: no costs, margins, suppliers, quotes, contacts, tax or money plans. Those live only in the owner’s Claude docs. What a site must show or do is fine in a request.

### Quality: every file you touch

1. **The shape exactly:** the headings and fields below, in that order, nothing missing, nothing extra.
2. **Organised:** one subject per file, in the right project’s folder; no stray files, no copies, no “notes” or “temp” files; new files only where this guide says.
3. **Clear:** plain English, short sentences, sentence case, dates as `YYYY-MM-DD`, money in the site’s currency format, figures with their units. The owner’s words quoted exactly; your summary says what should exist when it is done.
4. **Accurate:** every fact from a file or the owner; when unsure, a question for the owner, never a guess.
5. **Tidy:** no trailing spaces, one empty line between blocks, lists and tables aligned like the rest of the file. Leave anything you did not need to change as it was.
6. Read the file back once before committing.

### Saving: push to `main` only

1. Work on `main` itself, never on a branch of your own: `git checkout main`, `git pull origin main`, write, commit, `git push origin main`.
2. Commit message: `hub(chat): <project>: <short summary>`, for example `hub(chat): Shop: request for a print page`. One commit per message from the owner is enough.
3. Commit only files inside `owner/hub/`. Before committing, `git status` must show nothing changed outside it; if it does, undo that change.
4. If the push is refused because `main` moved, pull again and push again. If GitHub refuses a push to `main` outright, do not quietly push a branch instead: tell the owner in plain words that the push to `main` was refused and why, and ask whether to save the work on a branch so it is not lost (Claude Code then lists it at the next session start and merges it after the owner’s yes).
5. Tell the owner which file you wrote, for which project, and that it is on `main`.

**Request file shape**
```markdown
# <short title>

- Status: new
- From: chat
- Date: YYYY-MM-DD
- Feature: features/<file>.md   (only if part of one)

## What the owner asked
<the owner’s own words>

## Summary
<one to three lines: what should exist when it is done>

## Notes from Claude Code
<left empty by chat>
```

**Feature file shape**
```markdown
# <feature title>

- Status: planned | in progress | done
- Started: YYYY-MM-DD, from chat | code
- Projects: <ProjectFolder>, <ProjectFolder>

## What the owner wants
## How it works (the agreed design)
## The contract between the projects   (data shared, its exact shape, who calls whom)
## Each project’s part                 (a checklist per project; each project ticks only its own)
## Order                               (what must be done before what)
## Questions for the owner
## Log                                 (dated lines: what changed)
```

---

## If you are Claude Code in a project

The full rule is playbook 4.57. In short:
1. **At session start** the hook pulls this repository and lists the open requests and features for the project. Tell the owner in a few lines. **Work on a request only when the owner says so**; a request is the owner’s idea, not their yes (directive 4 still holds: plan, yes, build).
2. Set the request’s status as it moves: `accepted`, `in progress`, `done` or `declined`, with a dated line under “Notes from Claude Code”.
3. **Before the session ends**, rewrite the project’s `STATUS.md` from its own `docs/STATUS.md`, `docs/DECISIONS.md` and recent commits, with today’s date.
4. **Numbers on a site** (prices, delivery charges, limits, weights) come only from the owner, through a request or the owner in the session; never invent or change one, and ask the owner if in doubt.
5. **The notes copy** (`scripts/notes-copy.sh`) runs by itself at session start and end: it copies the project’s `docs/`, `AGENTS.md` and `CLAUDE.md` into `projects/<ProjectFolder>/notes/` and pushes. Keep the project’s own docs current, since they are what the phone chat reads. Keep business details out of them; a file holding some is listed in `notes-skip.txt` until it is cleaned.
6. A project changes only its own `STATUS.md`, its own requests and its own part of a feature file. It may add a new request to another project (that project’s session decides what to do with it), never edit that project’s files.
