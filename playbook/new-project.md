<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/new-project.md. -->

# Playbook topic: Starting a new project

Read this file before setting up a new project. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

---

### 6. Starting a new project

These steps set up a website from the templates. **Another kind of software** (a phone app, a desktop program, a command-line tool, an API on its own, a library, an extension, a game, a data job) first reads 4.48 and the topic file for its kind (the index names it), then follows the steps below that still apply: the decisions with the owner, the repository, the `docs/` folder, `CLAUDE.md` and `.claude/settings.json`, the keys, the tests and the safety settings, leaving out the website’s domains, hosts and pages.

Follow these steps in order. Each says who acts (**agent** or **owner**) and how to check it worked. Directive 4 still holds: the agent first says what it understood of the new project (what it is, who it is for, what it sells or shows) and waits for the owner’s yes.

**A. Decide, with the owner**
1. **Owner:** the project’s name, what it is for, who visits and what they come to do. **Agent** writes it into `docs/PRODUCT.md`.
2. **Owner:** the two domains (test and live) and the host for each (Vercel preferred, section 3). **Agent** writes them only into `docs/PROJECT_PROFILE.md`.
3. **Agent** reads the feature catalogue (4.43) with the owner and lists which features of earlier projects this one will reuse.

**B. The folder and the stack** (agent)
4. Create the folder next to `_playbook`, then run `sh _playbook/scripts/setup-project.sh <folder> --firebase <its-own-new-firebase-id>`. The Firebase id must be new; the script refuses one another project owns. It registers the project, copies this playbook in, and creates `CLAUDE.md`, the session-start hook, the `docs/` skeleton and the `AGENTS.md` pointer. **Check:** `sh _playbook/scripts/check-isolation.sh` prints nothing.
5. Run the framework generator: Next.js (App Router, TypeScript, Tailwind 4, ESLint), with `src/` or without as the owner prefers. Then add the stack of section 3 one package at a time, each checked before installing (4.18): `firebase-admin` and `server-only` (database), `firebase` (sign-in only), `zod` (every request body), `jose` (admin session), `lucide-react` (icons, imported one by one), `vitest` (tests); later only what a feature needs (`resend`, Razorpay’s script). Commit the lockfile.
6. TypeScript `strict` with `noUncheckedIndexedAccess`, `noUnusedLocals`, `noUnusedParameters`, `noImplicitReturns` (4.20). One `npm run check` script: types, lint over the whole project, the quality scan (copied from an earlier project’s `scripts/quality-scan.mts`), tests. **Check:** it passes with no warning.
7. The one-home files from day one (4.20): the address registry (`lib/nav.ts`), database paths (`lib/refs.ts`), form shapes and limits (`lib/patterns.ts`), the palette (`lib/theme.ts`, which `tailwind.config` reads), the site module (`lib/site.ts`, 4.14), the project’s Firebase identifiers in one file, and fonts through `next/font` in one file (4.11, 4.12: check the IAST set).

**C. Accounts and keys** (owner clicks, agent checks)
8. **Owner:** create the Firebase project (Firestore in the region nearest the visitors, Storage, Auth), its service account, the two hosting projects, the Razorpay account for this project only, the Resend domain and its sending-only key, and the repo’s fine-grained GitHub key (4.36). **Agent** records every id in the profile.
9. **Owner** pastes the values into `.env.local`, by the names in 4.44. **Agent** writes `.env.example` with every name and no value, and runs the key check. **Check:** every service answers and the payment key is a test key.
10. **Agent** builds the two hosting env files (4.14 item 10); **owner** imports them, sets each site to build its own branch only (4.14 item 9), and connects the domains. **Check:** a push to `test` builds the test site only.

**D. The safe base** (agent)
11. `.firebaserc`, `firebase.json`, Firestore and Storage rules that deny everything, deployed with `--project <id>` on the owner’s yes, then proven from outside (4.41). The project pin in the server’s Firebase start (section 2) and one `server-only` data module (4.1).
12. `.gitignore`: `.env*` with `!.env.example`, `*-firebase-adminsdk-*.json`, `*.pem`, `/temp/`, `data-export/`.
13. Security headers and an enforced CSP (4.9); rate limiting on every endpoint that writes (4.9); the error screen (4.21); `robots.ts`, `sitemap.ts`, the root JSON-LD and the share helper (4.10), with the test site kept out of search (4.14).
14. The data layers of 4.41 switched on with the owner’s yes: daily backups, point-in-time recovery, delete protection. **Check:** each read back from the live project.
15. Vitest with the in-memory database stand-in (4.20) and a first test for the riskiest rule (a price, a sign-in, a redirect allowlist).

**E. Hand-off** (agent)
16. Fill `docs/` (section 7) with what is true, mark the rest “not yet”, write `docs/STATUS.md` and `docs/PLAN.md` (4.27), and list in `docs/TECH_DEBT.md` every item of 4.18, 4.28 and 4.41 not yet met.
17. Commit, and push to `test` on the owner’s “push” (directive 11). **Check:** the smoke test (4.28) passes on the test site.
18. With the owner’s yes, the agent sets the repo’s safety settings itself (4.36): the `live` ruleset, Dependabot alerts, secret scanning where offered. **Check:** read back, and the check command’s run is green on `test`.
