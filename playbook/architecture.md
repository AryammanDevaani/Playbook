<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/architecture.md. -->

# Playbook topic: Architecture: how the code is built

Read this file before writing or changing server code, data reads, caching, redirects or links, anything touching domains or the two hosts, a database field, or code run on Windows. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

---

### 4.1 Data access boundary

- **Preferred:** Firestore rules deny all client access. Public pages read through one module (or one per kind of content, such as text and the shop) using the Admin SDK with `import "server-only"`. A “to-model” function (`toSession`) validates every field and drops unknown shapes. Publication flags (`isPublished`, `isActive`) are checked in the query and again after the read.
- **Legacy:** public reads use the web SDK against rules that allow `read: true`. Acceptable for genuinely public content only. Never put personal data in a collection with public read.
- On read failure return an empty or null result so the page shows its empty state. Never fall back to mock data in production code.
- Never add client-side writes to a public data module.

- **Spaces typed around a field are dropped, on save and on read**. One pure helper trims every text in a plain record (lists and nested groups too) and leaves the database’s own values (times, `serverTimestamp()`, `arrayUnion()`) untouched. The admin’s write layer applies it before every save, and every record reader applies it after every read, so a record saved earlier with “Title ” shows clean without editing stored data.

### 4.2 Caching

What we actually use, and when to choose each:

| Mechanism | Typical pages | Choose it when |
|-----------|---------------|----------------|
| `export const revalidate = 60` | Home, category, product, workshop, legal and about pages | Content the owner edits and wants live within a minute. |
| `export const revalidate = 300` | A short-link resolver | Lookups that bots can hammer with random URLs. Caps database reads. |
| `export const revalidate = 3600` | Reading pages, pages that rarely change | Rarely changing content; fewer function calls on the host. |
| `export const dynamic = "force-dynamic"` | A signed-in person’s own pages, scheduled-job routes | Must be fresh on every request. |
| React `cache()` | A record read by both `generateMetadata` and the page | De-duplicate the same read in one request. |
| `generateStaticParams` | Chapters, shelves, categories, products, legal pages | Known sets of pages. An empty list builds each page on its first visit and caches it from then on (verses, short links). |
| On-demand `revalidatePath` | An admin route called after every admin save | Owner edits must show immediately without waiting for the timer. Requires an authenticated session. |
| `Cache-Control` headers | Static assets a month; share images `public, max-age=3600, s-maxage=86400, stale-while-revalidate=604800`; `no-store` on payment verify | Assets and generated images. Never cache anything personal or payment related. |
| Module-level memory cache | None | Do not use it for correctness: serverless instances are short lived. |

Rules:
- Pick the longest TTL the owner can live with. Document the TTL next to the `revalidate` export.
- Anything an admin edits needs either a short TTL or an on-demand revalidate. Revalidating the whole layout after each save is simple and safe but broad.
- A page that reads cookies, headers or search params is dynamic. Know when you are opting out of caching.
- A route with a changing part (`[slug]`) is cached only once it has `generateStaticParams`, even one that returns an empty list. Without it the page is built again for every visitor and its `revalidate` time means nothing. Read the build’s route list to check (4.20).
- Per-route cache values are listed in each project’s `docs/ROUTING_CACHING_SEO.md`.

### 4.3 Redirects and aliases

- **All redirects and aliases go in `next.config` `async redirects()`.** Never duplicate a page or write a page-level redirect just to make an alias.
- `permanent: true` (308) for moves that will never come back (`/privacy-policy` -> `/legal/privacy-policy`, `/workshops` -> `/`). `permanent: false` for temporary or experimental routing, such as parking unbuilt sections on a landing page.
- When a section is moved, redirect the old prefix with `:path*` and update every internal link in the same change. A link-rewriting script misses template-literal URLs, so grep for the old prefix afterwards.
- `rewrites` for invisible swaps. A project can serve a small favicon for `/favicon.ico` with a `beforeFiles` rewrite.
- A redirect is not a substitute for fixing the sitemap. The sitemap must list only final, 200-OK URLs.
- Every project lists its redirects in `docs/ROUTING_CACHING_SEO.md`.

### 4.4 Shortlinks

Three variants exist. All resolve a short path to a canonical page and never render duplicate content.

| Variant | Path | Lookup | Redirect |
|---------|------|--------|----------|
| Explicit link document | `/[shortCode]` | `shortlinks/{code}` document with `destination` | `permanentRedirect`, page cached 300 s |
| Share id on the entity | `/[shortId]` | Query `shortId ==` across the collections that have one | 308 from a route handler |
| Numeric id table | `/store/[id]`, or a lone number under a section | A link document with `path`, followed only when it matches an allowlist built from the address registry, tested against hostile input | `permanentRedirect`, the answer cached for an hour |

**Preferred for new projects: the explicit link document**, with the reserved-word check (item 5) added. Rules:

1. Validate the shape with a regex before touching the database (for example `^[a-zA-Z0-9]{3,}$` or `^\d{3,}$`).
2. **Allowlist the destination.** For example, accept only `^/workshops/[a-zA-Z0-9-]+$`. This prevents open redirects. Never accept a full URL.
3. Owner creates short links in the database. There is no public creation API.
4. Use a permanent redirect so search engines consolidate on the canonical URL. The canonical page stays the only indexed page.
5. Reserve real routes. Keep a `RESERVED_ROUTES` list and refuse generated ids that collide. Static routes win over a dynamic `[code]` route at runtime, but a code that equals a future route name breaks that future route.
6. Cache the resolver or the page so random URLs from bots do not each cost a read.
7. Generated ids start short (3 characters) and grow by one when collisions pile up (`generateUniqueShortId`).
8. Share buttons use the short link when it exists, otherwise the full URL.

### 4.13 Windows and encoding

- Files are UTF-8 **without BOM**. A BOM breaks CSS and TS builds.
- PowerShell `Set-Content -Encoding utf8` adds a BOM on Windows PowerShell 5.1. Prefer the editor tools.
- Garbled text such as `â€”` or `Ã¤` in a file means it was saved in the wrong encoding. Fix by re-saving as UTF-8, do not “clean” by hand.

### 4.14 Domains, URLs and test versus live

Every project has a test site and a live site built from the same code. The domains differ, so no domain may appear in code.

1. **One setting.** `NEXT_PUBLIC_SITE_URL` holds the site’s own origin (no trailing slash). Set it on each hosting site: the test site gets the test domain, the live site gets the live domain. Read it in one module (`src/lib/constants.ts` or `lib/site.ts`) and import that everywhere. `src/lib/constants.ts` is the model.
2. **Fallback chain**, in this order: `NEXT_PUBLIC_SITE_URL`, the host’s production URL (Vercel `VERCEL_PROJECT_PRODUCTION_URL`, Netlify `URL`), the host’s deploy URL (Vercel `VERCEL_URL`, Netlify `DEPLOY_PRIME_URL`), `http://localhost:3000`. Vercel URL variables have no protocol, add `https://`.
3. **Where a domain must never be typed:** `metadataBase`, canonicals, Open Graph and Twitter URLs, JSON-LD, `sitemap.ts`, `robots.ts`, email links (unsubscribe, receipts), share links, payment-popup logos, origin or CORS allowlists, redirects, docs and examples. Use relative paths wherever the framework allows (relative `canonical` with `metadataBase`).
4. **A test site is found by nobody: no search engine, no AI, no listing; it opens only for whoever types its exact address**. `NEXT_PUBLIC_INDEXABLE=true` is set on live sites only; everything below holds whenever it is not `true`, which also covers the host’s own deployment addresses:
   - **Every answer carries the header `X-Robots-Tag: noindex, nofollow, noarchive`**, set once for all paths in the proxy or the host’s headers setting: pages, pictures, PDFs, feeds and API answers alike. The page tag (`robots: { index: false, follow: false }` in the root layout) stays as well, but a tag in HTML cannot cover a picture or a file.
   - **`robots.txt` lets Googlebot and Bingbot in and shuts everyone else out** (`Disallow: /` for `*`). Google and Bing must be able to fetch a page to see its `noindex`; a page they are refused can still be listed, address only, when a link to it exists anywhere. Every other crawler, the AI crawlers included, is refused outright, since some read pages without honouring `noindex`. The link-preview bots (Twitterbot, facebookexternalhit, WhatsApp, LinkedInBot, TelegramBot, Slackbot-LinkExpanding, Discordbot) are let in on public pages too: they fetch only a link someone shares, so test-site share cards can be tried before launch, and they list nothing.
   - **No sitemap and no `llms.txt`:** both answer 404 on a test site, and `robots.txt` names no sitemap.
   - **Nothing points to a test site:** never a link from the live site, an email, structured data, a share card, a social profile or a document others read (this section); a canonical never names a test address on the live site.
   - **Checked after every push to `test`** (the smoke test) and in the page audit: the home page, a picture and an API answer each carry the header; `robots.txt` reads as above; the sitemap and `llms.txt` answer 404.
   - **A test page already listed** is removed: the header first, then a removal request in Search Console and Bing Webmaster Tools for the test domain, through the owner’s existing accounts (directive 19); checked again a week later.
   - **What this cannot do:** a test site’s address is not secret. Every web address with a certificate is published in public certificate logs, and anyone can read them, so a person can still find and open the test site; search engines and AI will not list it. If a test site must open for nobody without a secret, the only sure way is a gate in the project’s own code (a secret link that sets a cookie, with the payment and courier webhooks left open), built only at the owner’s yes, since it changes how the owner and every check reach the site.
5. **Origin allowlists** (for example a newsletter endpoint) are built from the site URL setting plus localhost, never from typed domains.
6. **Email address domains** (studio mailboxes, sender addresses, blocked internal domains) are not site URLs. Keep them in env vars or one constant and list them in the profile.
7. **Secrets per site.** Env vars are set separately on every hosting site. Test sites use test Razorpay and test email keys only. Live keys exist only on live sites.
8. The profile (`docs/PROJECT_PROFILE.md`) is the only place that names the real domains.
9. **Each hosting site builds only its own branch.** The repo has two release branches, `test` and `live`. The test site builds only on a push to `test`, the live site only on a push to `live` (a merge of `test` into `live`). No site builds the other’s branch, and no site builds previews of other branches or pull requests. A push therefore costs one build, and a half-finished `test` push can never appear on the live host. Set it in each host’s dashboard, per site, never in a config file in the repo:
   - **Vercel:** Settings, Environments, Production, Branch Tracking: the site’s own branch. Then Settings, Build and Deployment, Ignored Build Step: “Only build production”.
   - **Netlify:** Build and deploy, Continuous deployment, Branches and deploy contexts: Production branch is the site’s own branch, Branch deploys “None”, Deploy Previews “None”.
   - Do not use `ignoreCommand` in `vercel.json` for this: the file is shared by both sites, and in one project it made the test site skip its own production build (tried and removed on 2026-10-09).
   - After setting it, confirm from the host’s deployments list that a push to `test` built on the test site only, and record that in the profile under “Host-specific parts”.
10. **One env file per hosting site, ready to import.** A project that deploys a test site and a live site keeps one file per site in its root, named `.env.<host>-<site>` (for example `.env.vercel-test` and `.env.netlify-live`), next to `.env.local` for the laptop. Each file holds every setting that one site needs, in the plain `NAME=value` form both hosts import in one step from their environment-variables screen, so setting up or repairing a site is one upload and never retyping.
    - The files hold real secrets. They are never committed to the project’s repository (the owner’s own keys repo, 4.44, is the one place they are kept outside the computers): `.gitignore` carries `.env*` with `!.env.example` as the only exception, and service-account key files (`*adminsdk*.json`) are ignored as well. Check both lines exist before the first commit.
    - The two files differ only where the sites differ: `NEXT_PUBLIC_SITE_URL`, `NEXT_PUBLIC_INDEXABLE=true` (live file only), and any key that has a test and a live form (item 7). The agent builds them with a script that copies values from `.env.local` and the key file without printing them (directive 2: a value is never shown in chat or in a log).
    - The file is the record of what is set on that site. Change a value in the file first, then import it; importing replaces the values of the same names on the host.
    - `.env.example` is committed and lists every name with a one-line note and no value. A new setting is added to all of them in the same change.
    - A private key is written on one line with its line breaks as `\n`, unquoted; the code that reads it turns them back (and strips quotes a host may add).
    - Do not put a value in a host file that the code pins itself (for example the Firebase project id): a host that scans its build output for secrets fails the build when it finds that value in the code.
11. **Every outside service is set up for both sites in the same step**. Whenever a service is given the site’s address (a payment or courier webhook, the sign-in provider’s authorised domains, the browser key’s website list, an email sending domain, an uptime check, a search console property), the test domain and the live domain are both added in that one sitting, each with its own secret where the provider allows two. Never one now and the other “at launch”: the half left for later is the one forgotten.
    - **Where a provider takes only one address** (some courier platforms hold a single webhook per account), it gets the live address, as long as both sites read the same database, since the site only uses the message to look the record up; where the sites keep separate data, each needs its own account or the one address goes to the site that books for real. Say which in the profile.
    - **Where the live site cannot answer yet** (its domain not connected), connecting it is the first step, not a reason to wait: the agent says so and proposes connecting it. Until then the live half is written in the profile and in `docs/STATUS.md` as owed, with the exact step.
    - Each set-up is read back on both sites (a test call the provider offers, or the site’s own answer to a request without the secret).

### 4.15 Host-neutral code (Netlify and Vercel)

Code must run on both hosts. Anything that exists on only one host is isolated and has a fallback.

| Host-specific thing | Rule |
|---------------------|------|
| `netlify.toml`, `@netlify/plugin-nextjs`, Netlify functions | Only for projects live on Netlify. Do not leave them in a Vercel-only project. |
| Scheduled functions (Netlify) | Do not run on Vercel. Keep the logic in an API route. Document which host runs the schedule (4.8). |
| `x-nf-*` or `x-vercel-*` headers | Read in one helper that tries each host’s header, then `x-forwarded-for` (4.9). |
| Host environment variables (`URL`, `DEPLOY_PRIME_URL`, `VERCEL_URL`, `VERCEL_ENV`) | Read only in the site-URL module (4.14). |
| Build or deploy settings | Listed in the profile under “Host-specific parts”. |

When you add something that works on one host only, add a line to “Host-specific parts” in `docs/PROJECT_PROFILE.md` and say what the other host does instead.

**Every Netlify or Vercel step one project learns is written down for all of them**. A way of doing something on a host that worked (a setting and where it sits, a command, the order of steps, a token’s scope, a fix for a host error, a limit found the hard way) goes into this playbook in the same session, in the topic it belongs to (this file for builds, branches and domains; `keys-and-github.md` for tokens; `data-and-ops.md` for schedules; `speed.md` for caching and images), with the date and the project it came from in `owner/EXAMPLES.md`. The project’s own `docs/RUNBOOK.md` keeps only its ids and values. A step that went wrong is written down too, with what to do instead. **Moving a live site from Netlify to Vercel** (the owner will move every one, at the owner’s timing; section 3): the first project to move writes the whole move here as numbered steps (Vercel project, env file, domain and DNS, the checks before and after, removing the Netlify parts), and every later move follows them and adds what it found.

### 4.17 Database or code: the agent decides as CTO

The rule: **what should be in the database is in the database, what should be in code is in code, and the agent makes that call as the project’s CTO.** Do not ask the owner where a piece of text belongs. Decide with the test below, do it, and report it. Moving a text between the two without changing its words is invisible work (directive 14).

**In the database, edited in the admin**
- Content the owner writes or would want to change without a developer: page copy, product and category data, prices, legal text, contact details and social links, glossaries, long reading text.
- Any fact or promise about the business that a visitor reads: delivery charge and times, return rule, payment promise, opening hours.
- Site-wide search and share text (default description, keywords).
- Lists that grow or change (helplines, shelves, FAQs).

**In code**
- Interface words: button and link labels, form labels, validation and error messages, small section headings, empty states. They belong to how the screen works, change with the code, and must render when the database is down.
- Structure: routes, navigation lists, which pages exist, redirects and aliases.
- The brand name constant, design tokens, identifiers and configuration that is not secret. Secrets live in environment variables (directive 2).
- Rules the system enforces: validation limits, pricing logic, security rules.

**The test:** would the owner edit it, or does it state a fact or promise about the business? Database. Is it part of how the interface works? Code. When a line is both (a label that carries a promise, such as “Total, delivery free”), it goes in the database with a plain interface word as the fallback.

**Rules that keep it safe**
- Database text is read on the server through the project’s one content module (4.1), cached per 4.2, and every admin save refreshes the pages that show it.
- A page never shows placeholder text for missing content: it shows its empty state or answers 404.
- A text never lives in both places. When it moves to the database, delete the copy in code in the same change.
- Do not move interface words into the database to make “nothing hard-coded” literally true. It slows pages, clutters the admin and gains nothing.

### 4.23 Names in the database

The rule: **every name a project stores is lowercase words joined by single hyphens, with one spelling in the database and in the code.** A new project starts this way. A project that already holds data in another style keeps it until the owner asks for the change, because renaming stored data is a migration (see the last list here).

- **What it covers:** collections, the document ids the site makes itself, fields, and every stored status and reason. Never an underscore, never a capital. The code reads the name as it is stored (`product["cover-image"]`); there is no second, code-side spelling to keep in step.
- **Group what belongs together**, so most names are one word and the rule costs little: `parcel { grams, length, width, height }`, `name { iast, sanskrit }`, `times { created, paid }`, one group for each language of a text. A detail in a group is written with a dot wherever it is named in code or in a log (`times.paid`).
- **An id made of two parts** joins them with a double hyphen (`{order}--{kind}`), which no slug can hold, so the parts can always be told apart.
- **Not ours to rename:** an id another company issues (a payment id), another company’s record kept as proof of what it sent, and a group whose keys are the owner’s data (short numbers, words) and not names the code chose.
- **Few names at the top.** What the business owns sits under a small number of holders that say what they are (the shop, the library, the owner’s words, housekeeping), not in a long flat list. A path’s depth costs nothing: it is not a read.
- **One record for one thing.** Two collections keyed by the same id (a person’s saved details, the same person’s choices) are one record with two groups. A list that is always read whole and stays small (every short link of one kind) is one document, so that it costs one read and can be changed in one transaction; it is rethought before it nears the size limit of a document.
- **Held by checks, not by memory** (4.20): after every test, the in-memory database is read and the test fails if it left a badly named collection or field (`lib/stored-names.ts`, `tests/helpers/setup.ts`); the scan refuses a badly named collection or id in the refs module; a read-only survey script draws the real database, names and counts only, and lists any name that breaks the rule (`scripts/db-survey.mts`).

**Changing the names or the shape of data that already exists**
- Copy, never move. One script in `temp/` (4.22) that refuses any project but its own, prints names and counts and never a value, never overwrites, and does nothing without `--write`. Read its dry run before writing.
- A field the script has no place for stops being silent: it is listed, and nothing is dropped unreported.
- After the copy, check it: counts, the survey, and what one record says about another (a parent exists, a number leads where it should).
- The old copy stays until the new code is deployed everywhere that reads the database, and is deleted only on the owner’s second yes (directive 7). Until the new code is deployed, nothing is edited in the admin: the deployed site still saves to the old copy.
- Indexes and expiry rules follow the fields: write the index file for the new names, and keep an old index in it for as long as deployed code still asks for it.

### 4.58 A plain static site on GitHub Pages

For a site that is only HTML, CSS and JavaScript files (no framework, no server), hosted on GitHub Pages and published by a GitHub workflow.

1. **The Pages source is “GitHub Actions”, never a branch.** With a branch as the source, Pages builds the branch itself and ignores the workflow, so every file in the repository goes online and nothing the workflow makes (4.58 item 3) exists. Check it in the repository's Pages settings (or the API's `build_type: workflow`) when the site is set up and whenever a built file answers 404.
2. **The workflow publishes an allow-list, never the whole repository.** It copies a written list of the site's own files and folders into the folder it uploads, and skips every dotfile inside them. A copy of everything with exclusions leaks each new file nobody thought to exclude: `docs/`, `CLAUDE.md`, `AGENTS.md`, the playbook copy, `.env.example`, `.gitignore`. A new page folder is added to the list in the same change; the runbook says so. After a deploy, check that a docs file and a dotfile answer 404.
3. **A key never goes into a page file. Call the outside API at deploy time instead.** A step in the workflow reads the key from a repository secret, calls the API, and writes the result as a plain JSON file into the uploaded folder; the page fetches that file. If the API fails, the step warns, keeps the last file or writes an empty list, and exits successfully, so one outside service never blocks a deploy. A scheduled run of the same workflow (daily, say) keeps the data fresh. A key that was ever in a public file is rotated, since Git history keeps it.
4. **One branch is allowed here** when the owner chooses it: Pages serves one site per repository, so a separate test site needs a second repository or host. The choice is written in the project's `docs/DECISIONS.md` and its `CLAUDE.md`; changes are checked locally (`python3 -m http.server`) before the push, and the live site is smoke-tested after it.
5. **The name search engines show is set in three places, the same in each:** `og:site_name` on every page, a `WebSite` JSON-LD block on the home page with `name` (and `alternateName` only for spellings the owner accepts), and the home page `<title>`. Canonical and `og:url` use the one address the site answers on (with or without `www`, as `CNAME` says).
6. **Cache busting by hand:** a stylesheet or script that changes gets a `?v=N` on its link, raised with each change, since Pages caches files for about ten minutes and browsers longer.
