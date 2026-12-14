<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/desktop-and-cli.md. -->

# Playbook topic: Desktop apps and command-line tools

Read this file before starting, building or releasing a program for Mac, Windows or Linux, a command-line tool, or a script other people will run. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

This file is **reference**: rules taken from the official documents named under “Sources”.

Last checked: 2026-12-02.

---

### 4.51 Desktop apps and command-line tools

**Desktop apps**
1. **Does it need to be a desktop app?** As with phones (4.50): a website or installable web app first, unless the program needs the computer’s files, offline work for long, hardware, or a place in the menu bar.
2. **Choosing how to build it:** Tauri (a web front end with a small Rust core, small downloads, strict permissions) by default; Electron (a web front end with Node.js, larger, the most widely used) when a library needs it; native (SwiftUI on Mac, WinUI or .NET on Windows) for a program that lives on one system’s features.
3. **Electron safety:** context isolation on, Node integration off in every window, a preload script that exposes only named functions, a content security policy (4.9), never load remote pages into a window with powers, and check every message coming from a window as untrusted. **Tauri safety:** grant each window only the commands and file paths it needs in its capabilities file.
4. **Signed and notarised, always.** An unsigned app is blocked or scary on both systems: on Mac, a Developer ID certificate and Apple’s notarisation (Apple Developer Program, 4.50); on Windows, a code-signing certificate or a signing service. These are paid accounts: say so and wait for the owner’s yes (directive 19). The signing keys live in the keys store (4.44), never in Git, and signing runs in the build, not on a laptop by hand where possible.
5. **Updates that check themselves:** the built-in updater of the framework (Tauri’s updater, `electron-updater`), with every update signed and checked before it runs, served over HTTPS.
6. Store the user’s data in the system’s own places (Application Support on Mac, `%APPDATA%` on Windows, the XDG folders on Linux), never beside the program, and secrets in the system keychain (Keychain, Windows Credential Manager, Secret Service).
7. Follow the system’s ways: its keyboard shortcuts, menus, dark mode, screen reader labels and window behaviour (4.47 holds here too).

**Command-line tools**
1. **`--help` and `--version` always work**, and `--help` shows a short usage line, every option and one or two examples.
2. **Output goes to the right place:** results to standard output, messages and errors to standard error, so `tool | other-tool` works. A `--json` option for output another program reads. No colour when the output is not a terminal or `NO_COLOR` is set.
3. **Exit codes mean something:** 0 for success, non-zero for failure (1 for a general error, 2 for wrong usage), so scripts can trust them.
4. **Safe by default:** a command that deletes or changes a lot asks for confirmation in a terminal and has a `--dry-run` that shows what would happen; `--yes` (or `--force`) skips the question for scripts. Nothing destructive happens because an argument was missing.
5. Errors say what went wrong and what to do next, in one or two lines, never a stack trace unless `--verbose` or `--debug` is given.
6. Settings come, in order of strength, from options, then environment variables, then a config file in the system’s config folder, then defaults. Secrets come from the environment or the keychain, never from an option (other users can see the command line in the process list).
7. Long work shows progress, and Ctrl-C stops it cleanly, leaving no half-written files (4.48).
8. Works on Mac, Windows and Linux unless it says otherwise: paths built with the language’s path tools, no shell-only tricks, text files in UTF-8 (4.13). Scripts kept in pairs (one per system) change together.
9. Shell scripts start with `set -eu` (and `-o pipefail` in bash), quote every variable, and are checked with ShellCheck.

**Releasing either kind**
1. Version numbers follow semver (4.53), with a changelog a user can read.
2. Builds come from the code host’s automation from a tagged commit, not from a laptop, with checksums published beside the downloads.
3. Install routes the owner already uses where possible (Homebrew, winget, npm for Node tools, the Mac App Store or Microsoft Store if wanted).

**Sources:** Electron security checklist (electronjs.org/docs/latest/tutorial/security); Tauri security and capabilities documents (v2.tauri.app); Apple notarisation documents (developer.apple.com/documentation/security/notarizing-macos-software-before-distribution); Microsoft code-signing documents (learn.microsoft.com); Command Line Interface Guidelines (clig.dev); NO_COLOR (no-color.org); the XDG Base Directory Specification (specifications.freedesktop.org); ShellCheck (shellcheck.net).
