<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/data-and-ops.md. -->

# Playbook topic: Data, jobs and recovery

Read this file before scheduled jobs, backups, deleting or exporting data, people’s data and privacy, costs, an incident. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

---

### 4.8 Scheduled work

- Netlify Scheduled Function (`netlify/functions/*.ts`, `config.schedule` cron) calls a normal API route over HTTP with `Authorization: Bearer $CRON_SECRET`.
- The route compares the secret, refuses when the secret is unset, and is `force-dynamic`.
- Windows must be idempotent: store a per-recipient “sent” flag so a retry or overlapping run does not resend.
- A run that reads a batch (`limit(50)`) must read only work still open. Reading a batch and then skipping finished records in code lets finished ones fill every batch, and new work is never reached once enough has piled up. Mark finished work with its own status and query by it, and test with more finished records than one batch.
- `CRON_SECRET` must be identical in the hosting environment and the local env file.
- On Vercel the schedule is a Cron job in `vercel.json` that calls the same kind of route; Vercel sends `Authorization: Bearer $CRON_SECRET` by itself once the variable is set on the site.
- A Netlify Scheduled Function runs only on Netlify. A project whose test site is on Vercel cannot exercise it there. Keep the real work in the API route (callable by hand with the secret) so the logic can be tested on any host, and say in the profile which host runs the schedule (4.15).

### 4.29 Recovery, cost and the people behind the data

Added 2026-10-16 from a long checklist of what quickly built apps lack before paying customers, kept to what applies to our kind of site (a shop and its content, sold to people, not to companies). Most of the checklist is already held by sections above (4.1, 4.6, 4.7, 4.9, 4.18, 4.20, 4.26, 4.28). **Targets until a project meets them;** each project logs its gaps in its plan.

**Undoing mistakes**
- Point-in-time recovery switched on for the database (Firestore: seven days, to the minute), as well as the daily backups; the restore drill (4.28) tries both.
- Nothing the owner made is deleted for good by one click: a deleted product or page is hidden and restorable for a while (30 days), then cleared by the daily job; orders are never deleted, only closed. The change log keeps the text before and after. **Built** (`lib/bin.ts`, `lib/admin-bin.ts`): the thing leaves its place at once and a whole copy goes to a bin entry in the same write, so no reader of the shop has to know about the bin; a product keeps its waiting list and its short number (still retired, so never given away); restore refuses to overwrite something new in its place; a person who deletes their account is taken out of the bin’s copies too.

**Money and data in their true form**
- Money as whole numbers in the smallest unit the site sells in (for example whole rupees, checked by the admin’s schema; paise only at the payment gateway); never floating-point sums of prices.
- Real people’s details are accepted: a plus sign or an apostrophe in an email, an apostrophe, a hyphen, accents and Indian scripts in a name or an address, each with a test. Dates are stored as times and shown in one time zone (4.20).
- The owner can take their own records out: orders and waiting lists to a spreadsheet (CSV) from the admin. **Built** (`lib/csv.ts`, `lib/admin-exports.ts`): a cell a customer typed that starts with `=`, `+`, `-`, `@` or a tab is given a leading apostrophe, or a spreadsheet would run it as a formula when opened; the file starts with a byte-order mark so Indian scripts open correctly; the download checks the admin session itself, is never cached, and is written to the change log, because it carries customers’ details out of the site.

**Knowing what it costs**
- A budget with email alerts on every paid account (the cloud project, the host, the email and social APIs), and spending caps where the provider offers them, so a runaway loop is seen the same day.

**When something goes wrong**
- A way to end every admin session at once (rotate the session secret) and every session of one customer (revoke their tokens), written in `docs/SECURITY.md` with the steps for a stolen laptop: revoke its sessions, rotate the keys it held, read the change log.
- `/.well-known/security.txt` naming where to report a vulnerability, so a stranger’s report reaches the owner privately.
- Bounces and complaints from the email provider are received (signed webhook) and the address is not mailed again, except for its own orders.
- Rollback is written in the runbook (the host’s instant rollback to the last good deploy) and tried once on the test site.

**The paths that make money, tested end to end**
- Before launch and after every change to them: in a real browser, on the test site, with the payment gateway’s test mode: add to cart, check out, pay with a test card, see the order and its emails. Unit tests with stand-ins (4.20) prove the logic; this proves the whole path.
- Order emails are sent in test mode to the main mail apps and read on a phone before launch.

**Owned by the business, not by one person**
- Every account, domain and repository in the company’s name once it is registered, each with 2-step sign-in and a written recovery path that does not depend on one phone. The project’s docs (4.27) are the memory that outlives any one session or person.

### 4.41 The data is never lost: every layer, set up on day one

The rule: **the safety measures below go into every project’s database.** Each layer catches a different accident; none replaces another. Each project ticks them off in its `docs/RUNBOOK.md` and lists what it lacks in `docs/TECH_DEBT.md` as P1.

| Layer | What it catches | How (Firestore) | Who |
|-------|-----------------|-----------------|-----|
| **The browser can touch nothing** | A stranger reading or writing with the public key | Rules deny everything, Firestore and Storage alike (4.1); every read and write through the server, pinned to its own project (section 2) | agent |
| **Proven from outside** | A rule that looks closed but is not | After every rules deploy and before launch: read, list and write as a stranger with the public key, on the live project, and expect 403 each time (read-only probes; a write probe aims at a path that cannot exist) | agent |
| **Daily backups, kept 90 days** | Losing the whole database, or finding a mistake weeks later | A backup schedule on the database (`gcloud firestore backups schedules create --database=<db> --recurrence=daily --retention=90d`), read back once | owner’s yes, agent runs |
| **Point-in-time recovery, 7 days** | A mistaken change to many records | `firestore:databases:update <db> --point-in-time-recovery ENABLED --project <id>`, read back. A repair reads the records as they were a minute before the mistake (`readTime`) and writes back only what changed | owner’s yes, agent runs |
| **Delete protection** | The database itself deleted by one command or click | `firestore:databases:update <db> --delete-protection ENABLED --project <id>`, read back | owner’s yes, agent runs |
| **A copy before every scripted write** | A one-off script that writes the wrong thing | Every script that writes first saves the records it will change into the ignored `data-export/` folder (named `<what>-before-<time>.json`), dry run by default, `--write` only on the owner’s yes, and adds a change-log entry; counts are read back after. An agent never opens `data-export/` (it may hold customers’ details) | agent |
| **The change log keeps before and after** | A wrong edit in the admin | Every admin save writes who, when, which record and the text before and after (4.18); a stored group (a map) is compared with its fields in name order, since the database returns them in any order and a plain comparison logs every save as a change, while a list keeps its order | agent |
| **A bin, not a delete** | Deleting a product or page by mistake | 30 days to restore (4.29) | agent |
| **Copy, never move** | A change to the data’s shape | 4.23: copy, check, delete the old only on a second yes | agent |
| **A restore that has been tried** | A backup that cannot be loaded | The restore drill (4.28): a backup into a scratch database, counts compared, the scratch copy deleted; also once from point-in-time recovery | agent, owner’s yes |
| **Keys that cannot reach far** | A leaked key | The browser key limited to the site’s own addresses and email-enumeration protection on (4.9); revoked sign-ins refused at once (`verifyIdToken(token, true)`); a service account for one project only (4.18) | owner’s clicks, agent checks |

- **Written down where the next person finds it:** `docs/RUNBOOK.md` says, for each accident (a bad deploy, a wrong rule, a wrong change to many records, a lost database), which layer undoes it and the exact steps, and is brought up to date the day a layer is switched on.
- **Checked, not assumed:** each setting is read back from the live project after it is set, and once a quarter with the restore drill; a layer that is only “planned” is never reported as on (directive 8).
- **Never from a test:** no test, survey or probe reaches another project or writes real records (4.20); every live call passes `--project <id>` (section 2).
