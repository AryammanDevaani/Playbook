<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/other-software.md. -->

# Playbook topic: Libraries, browser extensions, scripts and data

Read this file before making a library or package others install, publishing code as open source, choosing a licence, building a browser extension, or a script, data job or automation. Games have their own file, `games.md` (4.55). It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

This file is **reference**: rules taken from the official documents named under “Sources”.

Last checked: 2026-12-02.

---

### 4.53 Libraries, packages and open source

1. **Version numbers follow semver:** `MAJOR.MINOR.PATCH`; a major for anything that breaks users, a minor for something new, a patch for a fix. Below 1.0.0 anything may change, so reach 1.0.0 once people depend on it.
2. **A changelog a user can read** (`CHANGELOG.md`, newest first, grouped as added, changed, fixed, removed), like this playbook’s own.
3. **Small public surface:** export only what users need; everything else is private and free to change. Types (TypeScript declarations, Python type hints) ship with the package.
4. **Publish safely:** two-factor sign-in on the registry account, publish from the code host’s automation with trusted publishing (OIDC) and provenance where the registry supports it (npm, PyPI), never with a long-lived token on a laptop. Check what is in the package before publishing (`npm pack --dry-run`): no tests’ secrets, no `.env`, no source maps with private code.
5. **A licence before the first public commit.** No licence means nobody may legally use the code. MIT or Apache-2.0 for code anyone may use (Apache-2.0 adds a patent grant); GPL or AGPL only when the owner wants changes to stay open. The owner chooses; the agent explains the difference in two lines.
6. **Using other people’s code:** check each dependency’s licence fits ours (MIT, BSD, Apache-2.0 and ISC fit almost anything; GPL and AGPL can require our own code to be opened; “no licence” means do not use). Keep their copyright notices where the licence asks.
7. **A public repository holds nothing private** (section 8): no keys, no customer data, no internal names; secret scanning and push protection on (4.36). Check the whole history before making a private repository public, since a deleted key is still in old commits; a key that was ever committed is rotated, not just deleted.
8. An open project has a README (what it does, install, a short example), a `SECURITY.md` saying how to report a hole privately, and a contribution note if it takes contributions.

### 4.54 Browser extensions

1. **Manifest V3** for Chrome and Chromium browsers (Edge, Brave), and the same code for Firefox and Safari where possible with the WebExtensions API.
2. **Fewest permissions:** ask only for what is needed, prefer `activeTab` and optional permissions asked at the moment they are needed, over access to every site. Each permission is explained in the store listing; broad permissions slow review and scare users.
3. **No remote code:** all code ships inside the extension (the store rules forbid loading and running code from a server). Settings and data may come from a server.
4. **Pages are untrusted.** A content script treats everything from the page as hostile: never `innerHTML` with page data, check every message from a content script in the background worker before acting on it, and never expose a key to the page.
5. Data collected is declared in the store’s privacy fields and limited to what the extension’s one purpose needs (4.29); the Chrome Web Store requires a single, clear purpose.
6. A developer account is needed for each store (Chrome Web Store has a one-time fee): ask the owner first (directive 19).

### 4.56 Scripts, data jobs and automation

1. **A script that is run twice is a program:** it goes in the repository with a short comment at the top saying what it does and how to run it, and follows 4.51 (help, dry run, exit codes).
2. **Safe to run again:** a job that stops half way can be run again and finishes the job without doing anything twice (4.48).
3. **Read-only first:** a script that changes real data runs first in `--dry-run` and on test data, and asks before touching live data (directive 7).
4. **Data work is reproducible:** the raw input is kept unchanged, every step from raw to result is code (not edits by hand in a spreadsheet), and the versions of the tools are pinned (4.48). Python projects use one tool for environments and locks (`uv` by default).
5. Notebooks are for exploring; anything kept goes into a script or module with tests.
6. Personal data in a data job is the least needed, removed or masked as early as possible, and never copied to a laptop or a shared sheet without a reason (4.29).
7. Automations between services (a scheduled job, a webhook into another tool) use our own code and accounts the owner already has before a new automation service (directive 19), and each one is listed in the project’s `docs/RUNBOOK.md` with what it does and how to stop it.

**Sources:** Semantic Versioning (semver.org); Keep a Changelog (keepachangelog.com); npm trusted publishing and provenance documents (docs.npmjs.com); PyPI trusted publishers (docs.pypi.org); choosealicense.com and the SPDX licence list (spdx.org); GitHub secret scanning and push protection documents (docs.github.com); Chrome extension documents and Chrome Web Store program policies (developer.chrome.com); MDN WebExtensions (developer.mozilla.org); uv documents (docs.astral.sh/uv).
