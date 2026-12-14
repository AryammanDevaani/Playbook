<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/security.md. -->

# Playbook topic: Security

Read this file before any endpoint, form, sign-in, admin, header or CSP change, a new outside service, or a launch; and at every session start for directive 16. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

---

### 4.5 Admin and authentication

- Firebase Auth signs the owner in on the client. A server action then sets an `HttpOnly`, `SameSite=Strict`, `Secure` (production) session cookie holding a 24 h HS256 JWT (`jose`), session-scoped (no expiry date).
- `src/proxy.ts` guards `/admin/*` and `/api/admin/*`. Unauthenticated pages get a rewrite to the themed 404, unauthenticated API or Server Action requests get 401. The only open admin path is a secret gate path whose name comes from an env var.
- Admin API routes call `getSession()` themselves as well. Do not rely only on the proxy.
- Firestore and Storage rules limit writes to the admin identity. Rules are the real wall, the cookie and gate are extra layers.
- Admin and API paths send `X-Robots-Tag: noindex, nofollow`.
- **Google sign-in with roles: an owner and a view-only account** (2026-12-01). When more than one person needs the admin, each signs in with Google (fewest logins, directive 19), and one file lists every account with its role: the owner changes everything, a viewer sees every screen exactly as the owner does and changes nothing. That file is the one home (4.20): the sign-in, the session, the admin API routes and the admin screens read it, and the database and storage rules, which cannot import code, name the same accounts once more with a test that reads the rules files and fails on any difference. The traps:
  - A Google address counts only when the token says Google signed the person in (`firebase.sign_in_provider == 'google.com'`) and vouches for the address (`email_verified`), in the server check and in the rules alike; otherwise anyone can make a password account under the owner’s address and walk in.
  - The role is looked up from the session’s email on every request, never stored in the cookie, so removing an account ends its sessions at once.
  - Every admin route that changes something checks the role itself (401 with no session, 403 for a viewer); reading routes stay open to both.
  - The screens turn read-only through one context read by the shared buttons, forms (a disabled `fieldset` with `display: contents`), picture pickers and the rich-text editor (`readOnly`), plus a “View only” line; that is comfort, the rules and routes are the lock.
  - The admin’s CSP lists Google’s sign-in script (`https://apis.google.com`) and the project’s own auth domain as a frame source, built from the Firebase setting; public pages’ policy does not.
  - Test and live share one database, so the new rules go out with the release; the old sign-in stays accepted as the owner until every Google account has signed in on the live site, then it is removed and the rules deployed again.
- Never build these weaknesses into a project: verify the Firebase ID token on the server, never trust a client-supplied email, never log the gate path, never fall back to a hard-coded secret. The admin re-checks the allowlist on every request.

- **The two sign-ins end together** (2026-12-02). An admin that pairs a server session cookie with the browser’s Firebase sign-in can lose one and keep the other: Firebase’s session-only sign-in lives per tab, the cookie per browser, so a new or restored tab opens the admin with the cookie and no Firebase user, and every database rule that names the admin refuses (“Missing or insufficient permissions”). When the admin layout finds an admin screen with no Firebase user, it calls a server action that ends the cookie session and answers the hidden sign-in address (only to a caller whose session was valid; anyone else is sent home), and the tab goes there with the spinner still up, so no broken screen shows. The sign-in page itself is not an admin screen and is left alone. The hidden address is read in one file that the proxy and that action share. **Better still, keep the two from drifting apart** (2026-12-03, after the artist met a dead admin in a new tab on a live site): keep the Firebase sign-in in the browser (`browserLocalPersistence`), not per tab, so every tab has it while the cookie lasts; let the server start a session only from a sign-in made in the last few minutes (the token’s `auth_time`), so a kept sign-in can never renew the session by itself; and have the admin screens sign out a kept sign-in older than the session’s life. The step above stays as the net for a tab signed out elsewhere.

### 4.9 Security headers and CSP

- Set in `next.config` `headers()` for `/(.*)`: `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`, `Strict-Transport-Security` (with `preload`), `Permissions-Policy` (camera, microphone, geolocation off). Also set `Cross-Origin-Opener-Policy: same-origin-allow-popups` (keeps the Razorpay popup working) and `X-XSS-Protection: 0`.
- **CSP:** enforced in production, `Report-Only` in development. Every outside service (script, frame, image, connect) must be added to the list or it is blocked. `unsafe-inline` for scripts stays until nonces are adopted.
- Rate limiting (`checkRateLimit`): Firestore fixed window `rate_limits/{bucket}_{ip}`, fails closed. Client IP comes from the host’s own header (`x-nf-client-connection-ip` on Netlify, `x-vercel-forwarded-for` on Vercel, both set by the host and not forgeable), then the first `x-forwarded-for` entry. Never read `x-forwarded-for` directly. Keep this in one helper (4.15).
- Pin the Firebase project (section 2). Keep server-only code behind `import "server-only"`.
- `poweredByHeader: false` in `next.config`, so no answer says which framework runs the site (4.26: no server version in the headers).
- A public address that must read the body before it can check a signature (a payment or courier webhook) refuses an outsized body first, by its length header and by its size, well above what the provider sends (for example 256 KB).
- **A body is refused by its declared length first, then read in pieces and dropped the moment it passes the limit,** counted in bytes. Reading the whole body and measuring it afterwards lets a caller who lies about the length, or gives none, make the server hold all of it. One helper does this for every route and webhook.
- **A webhook that proves itself only with a fixed token is a nudge, not a fact.** Where the provider signs each message over its body with a time (a payment webhook), the message is trusted after the check. Where it sends only a shared token (many courier platforms), a copied token or a replayed message could claim anything, so the site reads from the message only which record it is about, then asks the provider’s own API for that record’s state and acts on the answer.
- **The limit in the code is not the only one.** A per-address limit kept in the database costs a write for every call, refused ones included, and a caller with many addresses is never slowed. The host’s own firewall rate rule stands in front of `/api/` (the owner’s click on the host), with the budget alert (4.29) behind it.
- The browser’s Firebase key is public by design: restrict it in the Google Cloud console (Credentials, the browser key, Application restrictions: Websites) to the site’s own addresses, and switch on email-enumeration protection in Firebase Auth. The list needs the test and live domains, **the sign-in domain** (`authDomain`: the Google sign-in window runs there, and sign-in breaks everywhere without it), and **the laptop with its port** (`localhost:3000/*`; `localhost/*` does not cover a port). Check it afterwards with one harmless sign-in call that claims another website (refused, 403) and one that claims the site (accepted). A referrer can still be faked outside a browser; Firebase App Check is the next layer.

### 4.18 Security baseline

The rule: **security is top priority on every project.** No site is ever “absolutely secure”; the aim is that every door is locked, every lock is checked, and a break-in is noticed. Each item below exists in working code in at least one project. A project that misses one lists it in `docs/TECH_DEBT.md` as P1 or P2 until it is fixed, and security gaps are raised with the owner at the start of every session (section 0, step 6).

**Data**
- **Rules that close a read go out only after the code that stops needing it is live on every site sharing the database** (2026-12-01). A rule that refuses visitors a query (drafts closed, a public read moved to the server) also refuses the old code still running on the live site, which then fails on its next refresh. Move the reads first, release that code to every site, then release the rules and check each site’s pages. A project with no command-line tool can release rules with the server library (`getSecurityRules().releaseFirestoreRulesetFromSource`), after a dry run that prints the lines that change.
- Firestore and Storage rules deny everything to the browser. All reads and writes go through the server with the Admin SDK behind `import "server-only"` (4.1).
- The server is pinned to its own Firebase project and refuses to start against another (section 2).
- Collect the least personal data the feature needs. Never put personal data in a document a visitor can read. Card, UPI and bank details never touch our servers (4.6).
- Keep a tested way to restore: an export of the database with counts, and the script that loads it back.

**Every request**
- Validate every input on the server with a schema, with length limits, before any database call. The browser is never trusted for a price, a role, an id it does not own, or an email address.
- Rate limit every endpoint that writes, sends or signs in, failing closed (4.9).
- Check the shape of an id before using it in a query. Allowlist redirect destinations (4.4).
- Errors shown to visitors say what to do, never why the server refused or what exists.

**Sign-in and admin**
- Admin identity comes only from a token verified on the server, checked against an allowlist on every request, with an HttpOnly, Secure, SameSite=Strict session cookie (4.5). Every admin page and every server action checks the session itself; the proxy is an extra wall, not the only one.
- Without a session the admin answers with the ordinary 404. The reason a sign-in was refused goes to the server log only.
- Every admin save is written to a change log: who, when, which document. Where the admin writes from the browser, one small module wraps the database’s write functions with the same names and arguments (set, update, add, delete): it reads the record, saves, reads it again, then adds one log entry with both copies; a log entry that fails is only warned about, never failing the save; the content modules import their writes from it, and the rules let the admin add log entries but never change or delete one. Subscribers’ records are not written through it, so no email address is copied into the log.
- The owner’s accounts that hold the keys (Google, the registrar, the host, Razorpay, Resend) have 2-Step Verification. Remind the owner until it is on.

**Payments**
- Section 4.6 in full: server-decided price, signature checks with a constant-time compare, the webhook as the source of truth, idempotent transactions, test keys anywhere that is not the live site.

**Secrets**
- Directive 2. Secrets live only in environment variables, are never printed, logged, pasted into chat or committed, and are rotated at once if they are ever exposed. Keys are scoped as narrowly as the provider allows (a Resend key limited to one domain, a service account limited to one project).

**Browser**
- Security headers and an enforced Content-Security-Policy (4.9). Report-Only is a temporary state with a tech-debt item, not a place to stay.
- Admin and API responses carry `noindex` and are never cached publicly. Test sites are not indexed (4.14).

**Dependencies**
- Run `npm audit --omit=dev` at the start of any security-related task and before a launch. Apply compatible fixes (`npm audit fix`), then run the full definition of done. A fix that needs a major version is a separate, tested change; record what remains and why in `docs/TECH_DEBT.md`.
- **When a library pins an old copy of a package and npm’s only offer is a downgrade,** move just that copy forward with a scoped `overrides` entry in `package.json` (`"<the library>": { "<the package>": "^<fixed version>" }`), never a global one, so no other package’s choice moves. Then run the full definition of done, record it in `docs/DECISIONS.md`, and remove the entry once the library raises its own range.
- **A security update moves only what it must** (2026-12-01). A framework’s patch release can pull newer lint rules with it (for example `eslint-config-next` bringing a stricter React hooks plugin that fails code which passed the day before). Update the framework alone, keep the lint tools on their old versions (pin the plugin if npm moves it), and make the stricter rules their own change, so a security fix is never held back by a style rule.
- **A new package is checked before it is installed:** it exists on npm under that exact name, has a real source repository, recent releases and real use. AI tools invent plausible package names, and attackers publish packages under those names. Prefer no new package at all (4.11).
- The lockfile is committed and the code host’s check installs with `npm ci`, so every build gets the same versions.
- **Install scripts are decided once and written down.** Which packages may run a script at install is recorded in `package.json` (`allowScripts`, written by `npm install-scripts approve` or `deny`): allowed only where the build truly needs it, refused otherwise, so every computer and the host behave the same and a new package’s script never runs unnoticed.
- **On the code host** (owner’s clicks, once per repository): secret scanning with push protection on, so a pasted key is refused before it lands; dependency alerts on; the `live` branch protected, so nothing reaches it unless the check command passed.
- **The project scans for keys itself too** (2026-12-01): the quality scan reads every file Git keeps or would keep (`git ls-files -co --exclude-standard`, so a new file is caught before it is staged) for the shapes of the keys the project holds (a payment key id, a private key, a code-host token, an email key, a service-account file, a cloud key outside the one file that may hold the public browser key), each shape asking for a real key’s length so a mention in prose or a made-up key in a test is not flagged, and prints only the kind and the line, never the text. The shapes live in one pure file with a test that builds its samples from parts, so the test never holds a whole key. It runs on the laptop and in the code host’s check alike, and is the only guard where the host does not offer secret scanning (a private repository on a personal plan).

**When something goes wrong**
- `docs/SECURITY.md` holds the incident steps: revoke the key, check the change log and the provider’s logs, tell the owner in plain words what was exposed.

### 4.32 Prove the locks before launch

Added 2026-10-17 from published pre-launch checklists the owner shared to learn from. 4.18 says which locks a site must have; this section says the owner’s site is tested against its own locks before it opens, so a gap is found by us first. **Targets until a project runs them;** each project lists what it has not run in `docs/TECH_DEBT.md`. Everything here is run only against the project’s own site, on the laptop or its own test site, never against another business or a live customer.

**Rule of proof.** A check counts only once it has been run, not read in the code. After a fix, the test is run again and must pass. The checks are kept as scripts in the repo (beside the tests) and run again before every launch; their results go in a table with any secret or token masked (directive 2).

**The access checks** (prove the data boundary of 4.1 and 4.18 holds): a page that is not signed in reads nothing a signed-in person reads; a signed-in person reads, edits and deletes only their own records, never another id’s; a visitor cannot raise their own role or set a field the server owns; a one-time link (a password reset) works once and is refused the second time. Each is a test against the in-memory database (4.20) and, before launch, one run against the test site.

**The limit checks** (prove 4.6 and 4.9 hold): the server refuses a price, quantity or id that the browser should not set, even when the request is sent straight to the API past a disabled button; a paid or metered action is still refused once the allowance is spent; many requests at once never let more through than the allowance; a form is given very long text, odd characters, negative numbers and empty values and still refuses cleanly; a post-login redirect only ever goes to our own pages (the allowlist of 4.4), never to `//`, `@` or another site.

**The input checks** (prove nothing a visitor types runs or reaches out): a script put in a name, comment or any text shows as text and never runs in the browser (the page audit, 4.26); if the site ever fetches a URL a visitor gives it, it refuses internal and metadata addresses; a document or page a visitor supplies cannot instruct an AI feature to read another person’s data or call a tool it should not.

**Kept as a list, and each finding doubted once** (from a published security-audit method, read 2026-11-11). An audit writes down every way in (each route, webhook, action, job) with what was checked and when, so “not looked at” is never mistaken for “safe”; and before a finding is reported, it is read again afresh with the aim of disproving it, and marked as seen running, read in the code, or still to confirm. The list and the open findings live in the project’s `docs/AUDITS.md`.

**Then fix and re-run.** Every gap found is fixed, the fix gets the test that would have caught it (4.20), and the whole set is run again before the owner is shown a before-and-after. Turning a protection off to confirm a test bites is done only in local code, for a moment, and never on a deployed site or a dashboard.

### 4.40 Visitors never see which services run the site

The rule: **no visitor can tell which database, storage or provider the site runs on.** Every file a visitor fetches (pages, pictures, fonts, icons) is served under the site’s own domain, at an address that reads like the site itself: a painting’s pictures under the painting’s own page (`/paintings/kamdhenu/kamdhenu-gallery-1200.webp`), never a provider’s address with a token (`firebasestorage.googleapis.com/...?token=`), never a framework’s resizer address (`/_next/image?url=...`).

- **Where it applies:** every picture’s `src` and `srcset`, share previews (`og:image`, `twitter:image`), structured data (`image`), emails, `llms.txt`, the sitemap, and the data a page hands its own scripts. A provider’s address may appear only in the admin, which visitors never reach.
- **How:** pictures are copied into the site at build time and named after their page (4.39); anything the build has not made yet is answered at the same address by a small route on the site that fetches it from the provider behind the scenes, accepting only the shapes of address it serves (a known folder, a plain name, a known width), so it can never be turned into a way to fetch other files. Records that travel to the browser carry the site’s own addresses, mapped on the server, never the provider’s.
- **Why:** it keeps the stack private (fewer clues for anyone probing for weak points), keeps addresses stable if a provider ever changes, reads well in search results and Google Images, and keeps a visitor’s browser talking to one domain.
- **Held by a check (target, not yet built):** the page audit (4.26) fails a built public page whose HTML names a provider’s storage or database host.
