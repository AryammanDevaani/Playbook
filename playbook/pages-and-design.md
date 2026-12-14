<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/pages-and-design.md. -->

# Playbook topic: Pages and design

Read this file before building or changing anything a visitor sees: a page, a layout, motion, a loading state, navigation, a form, the words on a button or in a message, the error screen; and the page audit before a release. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

---

### 4.21 The site’s own error screen

Every project has its own screen for the moment a page fails while it is being drawn. Without one a visitor sees the framework’s plain grey page: no logo, no way home, and a title the framework chose. For example `components/crash-view.tsx`, drawn by `app/error.tsx`, `app/(site)/error.tsx` and `app/global-error.tsx`).

- **Three files, one view.** An `error` file at the root of the app; one inside each layout group that draws a frame (so the header and footer stay on screen around the message); and `global-error` for a failure of the root layout itself. All three draw the same shared component.
- **In the house look**, built from the same pieces as the “page not found” screen so the two cannot drift apart: the logo, one plain line of what happened and what to do, a “Try again” button and a link home.
- **It reads nothing from the database.** This is the screen for the moment the database, or anything else, is not answering, so its words are interface words in code (4.17).
- **It never says why.** No error text, no stack, no reference a visitor could do anything with; the reason goes to the log (4.18).
- **Titled like every other page** (4.10). An error screen runs in the browser and cannot export metadata, so it renders `<title>` itself, from the one title helper.
- **`global-error` replaces the root layout**, so it brings the document, the stylesheet, the fonts and the body’s classes itself, each from the same constant the root layout uses.
- Read the framework’s own guide for the file before writing it: the name of the “try again” prop has changed between versions (`reset`, then `retry`).
- The words are the owner’s to approve (directive 14).

### 4.26 The page audit: what every built page must pass

Taken on 2026-10-15 from the rule set of an open-source SEO auditor (SEOmator, MIT, 372 rules in 20 groups), read as text and never run. Only the rules that hold for any of our sites are kept, and only those the sections above do not already state. **Built, for every site:** `scripts/playbook-page-audit.mjs`, an unchanged copy of `templates/scripts/` (the setup check names a copy that differs), run as `npm run audit` after the build, since a build needs the database and CI has none. It reads every page the build wrote (`.next/server/app`, `out/`, or a plain site’s folder), checks the head, body, links, schema and secrets rules below, and the site as a whole, with patterns and no package; exceptions go in `playbook-scan.json` with their reasons. Its first run on six sites agreed with the most complete project audit and found real faults in the others. A site may keep a fuller audit of its own beside it (redirects from the routes manifest, the sitemap, each secret setting’s value); what neither checks yet goes in `docs/TECH_DEBT.md`.

**Head of every page**
- Exactly one `<title>`, one meta description, one canonical (inside `<head>`, absolute, its own address, never pointing at the home page from another page), one viewport that never blocks zoom, a charset, a favicon, and a `lang` on `<html>`.
- No two pages share a title, a description or an `<h1>`. A title and its page’s description never say the same thing.
- A page that carries `noindex` has no canonical to another address, is not in the sitemap and carries no rich-result schema.
- `og:url` equals the canonical; `og:image` declares 1200 by 630.

**Body**
- One `<main>`, landmarks (`header`, `nav`, `footer`), headings that never skip a level and are never empty, one `<h1>`.
- No placeholder text (“lorem ipsum”, “TODO”, a template field left unfilled), no Markdown printed as text, no garbled characters (mojibake), no stale copyright year.
- Every image has `alt` text that describes it (not “image” or “photo”, at most about 125 characters, not a copy of the caption beside it), `width` and `height` or a sized box, lazy loading below the first screen and never above it.
- Every button and link has a name a screen reader can say; an `aria-label` contains the visible words; no `tabindex` above 0; no duplicate `id`; a skip link to the main content; inputs carry a label and the right `autocomplete` (email, tel, postal code); pasting is never blocked.

**Links**
- Every internal link leads to a page that answers 200 without a redirect chain; no `#fragment` points at a missing id; no link to localhost, `file://`, `javascript:` or plain `http://`.
- Links that look the same lead to the same place. No internal link carries `nofollow`. Every page except the home page is reached by at least one ordinary link in the body, not only from the menu, the footer or the sitemap.
- Every external link opened in a new tab carries `noopener noreferrer`.

**Sitemap and robots**
- `robots.txt` names the sitemap; the sitemap lists only canonical pages that answer 200 and are not `noindex`, with a real `lastmod` or none.
- Redirects are permanent (308 or 301) when the move is permanent, never a meta refresh or a script.

**Schema**
- Every JSON-LD block parses; each entity has its required fields; the organisation has one absolute `@id` used everywhere; what the schema says (price, stock, name) matches what the page shows.

**Speed and safety, from the built output**
- No source maps served to visitors; no server version in the headers; text compressed; static files cached for at least an hour; no GIF where a video or WebP would do; no outside script without an integrity hash or a CSP entry (4.9).
- No secret in the HTML or the JavaScript the browser receives (directive 2).

### 4.34 Motion: on the site, and in videos made by code

Added 2026-10-20 from a published motion-design lab the owner shared (videos made by an AI writing code, every prompt shown). **Targets until a project meets them;**

**On the site** (4.16 still holds: `transform` and `opacity` only, short, and nothing when the device asks for less motion)
- **One motion tokens file,** imported everywhere, no durations or curves typed inline (4.20): entrances ease out (`cubic-bezier(0.16, 1, 0.3, 1)`), moves ease in and out (`cubic-bezier(0.76, 0, 0.24, 1)`), exits ease in and run 40 to 50% shorter than their entrance. Linear only for progress bars and spinning.
- Feedback 100 to 200 ms, interface moves 200 to 500 ms, a hero reveal 600 to 900 ms. Position and size may overshoot; opacity and colour never do.
- One moving thing at a time draws the eye; anything else that moves starts 100 to 200 ms later and travels less. Nothing flashes more than three times a second (WCAG).

**Videos made by code** (Remotion, HTML, three.js), for social posts
- **The render rule:** every frame is a pure function of time `t`; no clock, no timers, no unseeded randomness; libraries pinned to an exact version; a loop renders frames 0 to N-1, never N (frame N is frame 0 again, which shows as a hiccup at the seam). Frames are rendered exactly by a headless browser, never by screen recording.
- **The world in a 3D tool, every word in code, on top**. A video made with a 3D tool (Blender) renders only the world: objects, light, camera, materials, the painted finish. Every word, number and label a viewer reads (titles, captions, names on objects, counters, the handle) is laid over the render in the code video tool (Remotion), never baked into the 3D scene, so its font, wording, colour and timing can change without a new render. A word that must look attached to something in the scene (a name on a shelf, a label on a box) is placed by an anchor file the 3D tool writes: for each frame, where that point falls on screen (0 to 1 across and down) and how large the thing looks there; the overlay follows the camera from it. Text kept in the 3D scene only to judge the blocking is hidden in the final render. Render the 3D frames as numbered images, not one video file, so a later change redoes only the frames it touches.
- **The brief is numbers, not adjectives:** the goal in one sentence, size, seconds and frames, colours from the site’s palette (4.20), fonts from the site’s own, each move with its curve and its frame range, and a list of banned defaults (gradients, glow, particles, dark backgrounds, everything fading in at once). Every adjective left in the brief is a decision left to the model’s default look.
- **Timed to the voice, on two clocks:** the narration is made with word timings (a voice service that returns them, or a local voice whose words are timed back by a speech-to-text model), and every event fires on its word; the read is tightened to fit, never padded. Idle motion (a blink, a bob, a twinkle) runs on its own clock and the story on another, so a rewind or a cut keeps the idle motion smooth. Camera moves ease in and out, zoom is eased in log space (a doubling feels the same at every size), and every pop is a damped spring.
- **Motion blur from sub-frames:** each output frame blends two or more frames taken a fraction of a frame apart, never a blur filter.
- **A story in beats:** the event on its word, pull back to show scale, dive in to make it personal, pull back out, the consequence with a live counter, an escalation, one light moment, a callback, the title. Each line of narration gets a move or a change; nothing holds still.
- **Another channel’s style is a source of technique, never of look:** its palette, characters and layout are not copied; the video uses the site’s own palette, fonts and characters.
- **Checked by frames before the full render:** stills at named frames and a contact sheet; every note names a frame number. Fixes that held become lines of the render rule.
- Text on screen stays at least 0.3 s per word plus 0.5 s, at 4.5:1 contrast on every frame. The picture must work muted. Sound, when added, lands a frame after its picture, at about -14 LUFS with peaks at -1 dBTP.
- Export to each network’s limits (X: H.264, `yuv420p`, `+faststart`; a GIF under 15 MB and 350 frames), and post the exact brief with the work when it is shared as a showcase.

### 4.35 Skeletons: what a visitor sees while a page is on its way

The rule: **every wait has a skeleton, never a blank page, a spinner or the word “Loading”.** The one exception is a button pressed and waiting on its request: it shows the one small spinner in place of its words. A skeleton is the page’s own shape in quiet blocks, so the eye already knows where the photo, the name and the button will be, and nothing jumps when they arrive (4.16: layout shift). **Built** (`components/skeleton.tsx`, a render test in `tests/skeleton.test.ts`); its public pages’ `loading.tsx` files were taken out again on 2026-10-26 (below), leaving the admin’s and the screens that wait in the browser.

- **One file draws every skeleton** (4.20): one block component (a `Bone`) and one skeleton per kind of page (the home page, a category, a product, a reading page, a list, a text page, an admin screen, a form). A `loading.tsx` only re-exports the right one (`export { ProductSkeleton as default } from ...`), so two loading screens can never drift apart.
- **The page’s own frame and sizes.** A skeleton is drawn inside the same page shell, at the same width, with blocks at the sizes of what replaces them: the photo’s box in its shape, a title’s height, two lines of a card’s name, a button’s height. It is not a generic grey page; a page without a shape of its own falls back to the nearest one (a title and paragraphs).
- **In the palette, solid** (4.12, 4.20): blocks in the site’s quiet tint, one shade darker on a panel that is itself that tint. No gradient shimmer, no shadow, no colour of its own.
- **Motion:** a slow pulse in opacity only, under `motion-safe`, standing still where the device asks for less motion (4.16, 4.34). It is the one loop the site allows, and it lasts only while the content is on its way.
- **Said once to a screen reader:** the blocks are `aria-hidden`, and one `role="status"` line, visually hidden, says what is loading (“Loading the product”). A skeleton shows no other words. A skeleton that is a whole page keeps the page’s one `<main>`; where the page’s heading needs no data (a checkout’s title), it is shown for real from the first moment.
- **Reads nothing.** A skeleton is shown exactly when the data is not there; it imports no database reader and no client hook, so it renders on the server and in the browser alike.
- **Where:** a `loading.tsx` only for a page drawn afresh on every visit that a visitor waits on (an admin screen read live, a signed-in page). Where one folder holds pages of different shapes, a route group gives a page its own folder, so its skeleton is not the others’. A part of a page that loads later (a section of figures) has its own `<Suspense>` with a skeleton of that part. A screen that waits in the browser (the sign-in state, a stored cart, records fetched after the page loads) draws the same skeletons in place of a word.
- **Never on a prebuilt page**. A page that is static, or whose every record `generateStaticParams` lists, never waits on the server, and a `loading.tsx` above it still goes into its built HTML: the skeleton first, the real page in a `<div hidden>` that only a script swaps in. Such a page is unreadable without scripts and larger (4.16). Prebuild what can be prebuilt (list every record), and keep `loading.tsx` for what truly waits. **A page built on its first visit and then cached** (an empty `generateStaticParams`) is no exception: its first render is kept as its cached HTML, skeleton first and the page hidden, for every visitor after. A cached public page never has a `loading.tsx`, and a test lists the `loading.tsx` files the project allows (`tests/skeleton.test.ts`). Check the built HTML of a page with one: no `<div hidden id="S:` ahead of its main content. A picture never holds back the page’s text either: it keeps its own skeleton in a box of its final shape.
- **Status codes stay true.** A loading screen can start the answer before the page knows the address is made up, which would turn a 404 into a 200. After adding one, the status of made-up addresses (a product, a verse, a short link) is checked on the built site and must still be 404 (pages built on demand are rendered whole before they answer, so they stay 404).
- **Tested:** a render test draws every skeleton and checks the one status line, no visible words, the motion guard and the landmark. The look itself is checked in the browser by slowing the page’s own requests (4.31).

### 4.42 The back button

The rule: **every rule and every change about the site’s back button is written here, in the same change.** Built (`components/site-header.tsx`, `lib/visit-trail.ts`, `parentPath` in `lib/nav.ts`). A project that has no back button yet adds one only on its owner’s yes (directive 14).

- **Where:** in the header, on the far left, the same at every width. An arrow with no words, named “Back” for screen readers, in a tap target of at least 44px.
- **Not on the home page:** every path begins there, so there is nowhere to go back to.
- **Always inside the site.** It never takes a visitor to another site, such as the search engine they came from. `history.length` cannot promise this, because it counts pages of other sites too, so the site keeps its own memory of the pages walked in the tab, in memory only.
- **Came from a page of the site:** returns to that page, as the browser’s own back does, at the scroll position the browser kept.
- **Came from anywhere else, or the page was reloaded:** goes one level up the site’s hierarchy (a product to its category, a category home, a verse to its chapter), skipping levels that are parked behind a redirect. Going up replaces the current page in the history, or the next press would land back on it. The hierarchy comes from one function in the address registry, with a test.
- **After paying:** the order-placed page replaces the checkout, and its back goes up the hierarchy, so neither the button nor the browser’s own back returns to a paid checkout.
- **A page whose parts open through the address’s query** (an account page’s `?part=orders`): up leads from an open part to the page’s own menu, and from the menu home; a part the page does not know leads home. The query is read at the press (`window.location.search`), never through a hook, which would stop every cached page from being drawn ahead.

### 4.47 Usability: every state, every message, every form

Taken on 2026-11-30 from a university course on user-centred design (Nielsen’s heuristics, WCAG 2.2, UX writing), read as text. Only what the sections above do not already say, and only what fits our sites, is kept. These are targets: a project that falls short lists the gap in `docs/TECH_DEBT.md`, and a change to words or layout a visitor sees waits for the owner’s yes (directive 14).

- **A pop-up moves nothing else**. A message that appears after a press (a refusal such as “checked a moment ago”, an error, a confirmation) lies over the page: a fixed layer with its own backdrop, or a toast pinned to a corner, never a line inserted into the page that pushes the content below it down or the button beside it sideways. Success needs no message when the screen itself changes (a new “last checked” time). A button whose label changes while it works (“Check again” to “Checking…”) keeps one width. One pop-up component per site, reused everywhere.
- **One main action per screen.** Each page has one thing the visitor most likely came to do, and its button is the most visible thing on the first screen; every other action is quieter (an outline or a link). Menus keep to about seven top-level items, grouped when there are more.
- **Every screen has every state, and every control too.** A screen: loading (4.35), empty, error, success, and offline where it can happen. An empty state says what will be there and gives the next step (“No orders yet” with a link to the shop), never a blank box. A control: rest, hover, a focus ring that can be seen, pressed, disabled, busy (4.43’s busy button). A missing state is the most common fault, so the browser check (4.31) walks each one.
- **Error messages: what happened, what is safe, how to fix it.** In plain words, calm, never blaming the visitor, with the order number when there is one. A failed payment says whether money was taken (“Your bank declined the payment. No money was taken. Try UPI or another card.”); a bad field says what a good one looks like (“Enter a 6-digit PIN code, like 400056.”). Never a bare “Error”, “Invalid input” or a code.
- **Buttons that do something start with a verb and name the result:** “Add to cart”, “Save address”, and a payment button shows the amount (“Pay ₹349”). Never “Submit”, “OK” or “Click here”. A button or link that only leads to a page is still named after its address (4.12). One word for one thing, everywhere on the site.
- **Forms.** A visible label above every box, never a placeholder alone (it vanishes as the visitor types). Checked when the visitor leaves a box, not at every keystroke, with the message under that box; what was typed stays after an error. Nothing is asked twice in one flow (WCAG 2.2, “redundant entry”), and what can be worked out is filled in (city and state from the PIN code, 4.43). A time limit (a one-time code, a held cart) can be extended.
- **Autofill and controlled forms** (found 2026-12-12; every React form with boxes that hold state). A browser’s autofill can put every value in first and announce them after; a change handler that reads only the announced box lets the first redraw put every other box back to what the state held, so the boxes empty and the form says “fill in”. Each change reads every box of the form as it stands (`event.target.form.elements`), with a pure helper and a test. A phone box keeps its digits only and drops a leading country code or trunk 0 when that leaves the national length, in the box and in the server’s schema alike, since autofill from a contact card brings hidden direction marks, spaces and `+91`. A signed-in buyer’s saved details are filled the moment the page opens from the device’s own copy of their account (kept for the account page, wiped on sign-out), then checked against the account once sign-in loads: a box not touched takes the fresh value, and if the person is someone else the guess is taken back; nothing typed is ever overwritten.
- **A third-party script a page needs on every arrival** (a payment window): set the ready state in Next’s `<Script onReady>`, never `onLoad`. A script loads once a visit, so on a second trip to the page without a reload `onLoad` never fires again and whatever waits for it (Pay) stays off. Sign-in allows pasting and password managers and never asks the visitor to solve a puzzle (WCAG 2.2, “accessible authentication”).
- **Big enough to tap, readable without colour.** Every target at least 24 by 24 CSS pixels (WCAG 2.2, 2.5.8), and the main actions at least 44 by 44 on a phone. Colour is never the only signal (an error also has words or an icon). The page still works with the text at 200%.
- **Undo rather than “are you sure?”.** Removing something the visitor can get back (a cart line, a saved address) happens at once with an “Undo” in the message; a confirmation is kept for what cannot be undone (directive 7 for the owner’s admin).
- **A review against Nielsen’s ten heuristics** before a new page or flow is called done, as part of the browser check (4.31): status always visible, the visitor’s own words, a way back from every step, consistency, errors prevented, choices shown rather than remembered, shortcuts for returning visitors, nothing extra on the screen, errors that help, and help where it is needed. Each problem is reported as: what is wrong, which heuristic, the fix, high or low priority.
- **Not taken from the course, on purpose:** analytics and heatmap tools (Google Analytics, Hotjar, Clarity) set cookies and need accounts (4.38, directive 19; cookie-free statistics, 4.28); urgency colours, countdown timers and gradients (4.12, luxury means restraint); security and payment badges (4.40); A/B tests and recruited test groups, which need more visitors than our sites have. The cheap stand-in: before launch, watch one real person who has never seen the site buy something on the test site, without helping, and note where they hesitate.
