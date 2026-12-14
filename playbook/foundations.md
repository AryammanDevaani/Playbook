<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/foundations.md. -->

# Playbook topic: Foundations for any software

Read this file before starting any project that is not a website built from the templates, before choosing a language, framework or library, before adding a dependency, and before code that handles dates and times, money, text in many languages, IDs, retries or files. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

This file is **reference**: rules that hold for every kind of software, taken from standards and the official documents named under “Sources”, not only from the owner’s own projects. Where it and a website rule elsewhere in the playbook disagree, the website rule wins for a website.

Last checked: 2026-12-02.

---

### 4.48 Foundations: what every kind of software gets right

**Pick the kind first, then read its file.** Before any code, say in one line what is being made, since each kind has its own rules: a website or web app (the rest of this playbook), an app for phones (4.50), a program for a computer or the command line (4.51), a service or API that other code calls (4.49), a feature built on an AI model (4.52), a library, a browser extension, a game, or a script or data job (4.53). Many products are two kinds at once (a shop with an app, an app with an API); each part follows its own file.

**Choosing the stack**
1. **Boring and well-supported beats new.** Choose the language, framework and database with the longest support, the largest community and the best official documents for the job; a new tool needs a reason written in the project’s `docs/DECISIONS.md` (section 7). Use the reference stack (section 3) for websites unless there is a reason not to.
2. **One language across the project where it fits.** TypeScript runs the website, the server, a phone app (React Native with Expo) and a desktop app (Tauri or Electron front end), so one person can hold all of it. A different language is chosen when the job needs it (Swift or Kotlin for an app that lives on the device’s own features, Python for data and machine learning, Go or Rust for a small fast server or tool).
3. **Supported versions only.** Use a version of the language and framework that still gets security fixes (for Node.js, an even-numbered release in active or maintenance support), and write the version down where tools read it (`engines` in `package.json`, `.nvmrc`, `.python-version`, `rust-toolchain.toml`).
4. **Fewest new accounts** (directive 19): prefer what the owner already signs in to.

**Dependencies (any language)**
1. **Each one earns its place.** Before adding a package, check: is it needed, or is it ten lines of our own code; is it maintained (a release in the last year, issues answered); how many packages does it pull in; what is its licence (4.53); is its name spelt exactly right (a look-alike name is a common attack).
2. **The lockfile is committed and installs are exact** (`npm ci`, `pnpm install --frozen-lockfile`, `pip install --require-hashes` or `uv sync --locked`, `cargo build --locked`), so every machine and every build gets the same code.
3. **New releases wait.** A package version published in the last few days is not installed unless it fixes something we need: most hijacked releases are caught and pulled within days. Use the package manager’s own setting for a minimum release age where it has one.
4. **Install scripts are off by default** where the package manager allows it, and turned on only for the packages that need them.
5. **Audit before a release and in every security task** (`npm audit --omit=dev`, `pip-audit`, `cargo audit`, or the code host’s alerts), and turn on the code host’s dependency alerts and secret scanning (4.36).
6. **Update on purpose, not in bulk:** one major upgrade at a time, read its upgrade guide, run the full check after each.

**Configuration and secrets**
1. Settings that differ between test and live come from the environment, never from the code (4.14). A secret is never in the repository, the app bundle, a log or an error message (directive 2).
2. **Anything shipped to a user’s device is public.** A key inside a phone app, a desktop app, a browser extension or front-end code can be read by anyone. Only keys made to be public (a Firebase web config, a payments publishable key) go there; everything else stays on a server the user calls.
3. The program refuses to start, with a clear message, when a required setting is missing, instead of running half-configured.

**Errors and logs**
1. **Fail loudly in development, gracefully for the user.** An error is either handled (with a message the user can act on, 4.47) or reported; it is never swallowed by an empty `catch`.
2. **Logs are for the people who run the software:** one line per event, with a time, a level and a request or job ID, and never a secret, a password, a full card number or more personal data than the job needs (4.29).
3. **Crashes are collected** where the kind allows it (the app stores’ own crash reports, the host’s logs), and looked at before each release.

**Dates and times**
1. Store and send moments as UTC in ISO 8601 (`2026-12-02T09:30:00Z`) or as a Unix time; convert to the person’s time zone only when showing it.
2. A date with no time (a birthday, a due date) is stored as a date (`2026-12-02`), not as midnight in some zone, or it moves a day for someone.
3. Use the platform’s time-zone database and `Intl` (or the language’s equivalent) for formatting; never add or subtract hours by hand. Days are not always 24 hours long where clocks change.

**Money**
1. Amounts are whole numbers in the smallest unit (paise, cents), or a decimal type, never floating point: `0.1 + 0.2` is not `0.3`.
2. Every amount carries its currency. Rounding happens once, at a stated point, with a stated rule.
3. Show money with `Intl.NumberFormat` (or the equivalent) for the person’s locale and the amount’s currency.

**Text and languages**
1. UTF-8 everywhere: files, databases, APIs, terminals (4.13 for Windows).
2. A “character” is not a byte or a code unit: an emoji or an accented letter may be several. Cut, count and compare text with the language’s grapheme and normalisation tools (NFC), and compare names and emails in a case-insensitive way only where that is correct.
3. Words a person reads live in one place per language, so a second language is a translation, not a code change. Leave room for longer words and for right-to-left scripts in layouts.

**IDs, retries and doing things twice**
1. IDs that leave the system are random and unguessable (UUID v4 or v7, or the database’s own random IDs), never a counter a stranger can step through.
2. **Anything that can be retried must be safe to repeat** (idempotent): a payment, an email, an order, a webhook handled twice does the work once (4.6, 4.49).
3. Retries wait longer each time, with a little randomness, and give up after a set number, telling someone.
4. Two things changing the same record at once is planned for: a transaction, a version check, or one writer.

**Files and data**
1. Write a file in full to a temporary name, then rename it into place, so a crash never leaves half a file.
2. Never trust a file’s name or extension; check its contents and size (4.18).
3. Data that matters has a backup that has been restored at least once (4.41).

**Git and the repository**
1. One repository per product, a README that says what it is and how to run it, `.gitignore` before the first commit, and no build output, `node_modules`, `.env*` or key files in Git.
2. Small commits that each say why. The default branch always builds.
3. Pull requests (or, working alone, a review of the diff by the agent before committing, 4.20) for anything shared with others.

**Accessibility, privacy and security are part of every kind.** A desktop app, a phone app or a game is used by people with screen readers, large text and one hand, just like a website (4.47, 4.26); every kind collects only the personal data it needs (4.29); every kind follows the security baseline that applies to it (4.18).

**Sources:** OWASP Top 10 and ASVS (owasp.org); OpenSSF Scorecard and its supply-chain guides (openssf.org); the Node.js release schedule (nodejs.org/en/about/previous-releases); The Twelve-Factor App (12factor.net); RFC 3339 and ISO 8601 for dates; the Unicode Standard Annex 29 and 15 (text segmentation and normalisation); W3C Internationalization guides (w3.org/International).
