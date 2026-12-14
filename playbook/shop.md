<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/shop.md. -->

# Playbook topic: Shop: payments, checkout, email and launch

Read this file before anything touching money, orders, checkout, product pages, Google Shopping, customer emails, or a site’s first sale. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

---

### 4.6 Payments (Razorpay)

A payment that cannot be fulfilled is either refunded automatically or marked for the owner to refund by hand; the rules below hold either way.

1. **The server decides the price, capacity and open/closed state**, always re-read from Firestore. Never use an amount from the request.
2. Validate and size-limit input (body length, field lengths, email, normalised phone). Rate limit the order endpoint.
3. Order `notes` carry what the webhook needs (slug, name, email, attestation hash, verify token). The webhook re-fetches the order from Razorpay and compares id, amount and currency before trusting it.
4. **The webhook is the source of truth, not the browser.** Verify `x-razorpay-signature` (HMAC SHA-256 over the raw body, `crypto.timingSafeEqual`). Reject missing signature, missing secret and malformed payloads.
5. Idempotency: the registration document id is the payment id. A Firestore transaction reads current state first and returns early for already-processed payments. Capacity check and `registeredCount` increment happen in the same transaction.
6. Anything that cannot be fulfilled (sold out, unknown workshop, amount mismatch) is written to a recoverable collection (`lost_payments` or a `pending_refund_*` status) and refunded. Before refunding, reconcile with Razorpay to avoid double refunds. Failed refunds return 500 so Razorpay retries. A different payment for an order that is already paid is money taken twice: it goes to the same collection, and the order is left as it is. A payment already in that collection is never written again when its event repeats, or the owner’s “dealt with” mark is lost.
7. A random `verifyToken` created at order time lets the browser poll `/verify` without exposing other people’s orders. Verify responses use `no-store`.
8. Side effects (emails) go through the outbox (4.7), never inline in the webhook.
9. Test keys in development, live keys only in production env. The public key id is public, the secret and webhook secret never are.
10. Do not change payment, webhook or reminder code while something is on sale unless it is broken.

### 4.7 Email (Resend) and the outbox

- One Resend account serves all projects. Each project adds its own domain and holds only a key with **Sending access limited to that domain** (never Full access). The account quota and sending reputation are shared, so handle unsubscribes and watch bounces.
- **Customer addresses live only in our own database.** The email provider is given an address at the moment a message is sent to it, and nothing more: no contact lists, audiences, segments or broadcasts are created at the provider, and no address is uploaded there ahead of time. A newsletter is sent by our own code, one message per recipient, from our own subscriber list. The provider still keeps a log of what it sent for a limited time; that cannot be avoided, so say so on the privacy page.
- A person is on a newsletter list only by their own choice, with a confirmed address, and every such email carries a signed unsubscribe link that works without signing in and acts on a button press, not on opening the page (mail apps open links by themselves). Emails about an order are not a newsletter and are always sent.
- **A quarterly account notice to every account**. Once every three months each person with an account gets one short email: that they have an account under this address, what is kept with it (for example name, saved address, orders, waiting lists), a link to sign in and see it, and a link to delete it. It sells nothing (no products, no offers), so it is a notice about the person’s own data, not a newsletter, and goes to every account whatever their newsletter choice. It still carries a signed link that stops it in one step without signing in, because unwanted mail draws complaints that hurt every email the domain sends. Sent by the project’s own code through the outbox, one message per person, spread over days within the provider’s limits; the Privacy page says it is sent. Why: a person knows the shop holds their data and can remove it, and nobody opens a second account by mistake. Its words are the owner’s to approve (directive 14).
- One shared module owns layout, fonts, escaping and the sender. Routes pass content only.
- Escape every dynamic value (`escapeHtml`) before it enters email HTML.
- Images in emails must be PNG or JPG. Gmail and others show a broken icon for SVG.
- **The logo travels inside the email** (an inline attachment with a `content_id`, shown by `<img src="cid:logo">`), never as a link to the site: many mail apps hide pictures from the web until the reader allows them, so a linked logo shows as a blank box. Attach it only when the HTML uses it.
- **What an order email carries** (built 2026-12-13). The order is named by a short number of its own, never the payment provider’s code, drawn at random when the payment arrives (eight digits) so it says nothing of how many orders there have been; older orders fall back to the provider’s code through one label function. Each line keeps the MRP it was sold under, so the email strikes it as the site does. The shipped email gives the courier’s tracking number and a link to follow it. The buyer’s emails end with a link to the delivery and returns policy, and their closing words repeat its delivery time and damage window exactly (read the page, never memory). The owner’s alert names the box, the tracking number and the label: the courier is booked first and the emails sent after, and a booking that failed says why in the alert.
- **Emails wear the site’s own look and change with it**: colours from the one palette file, fonts from one file that names each font file and its weight (the site and the emails both read it), `@font-face` pointing at the font files served from the site (moved to the public folder so they have an address), with a web-safe stack after them for mail apps that ignore web fonts. The sender’s profile picture in Gmail is set by the domain (BIMI with a verified mark) or the Google account, never by the email itself.
- **Outbox pattern:** write an `email_outbox/{id}` document inside the same transaction as the business change. A processor claims each document with a transactional lease (`leaseExpiresAt`), sends, then marks `delivered` or `failed`. After 5 attempts the item becomes `dead_letter`. Delivery is at-least-once, so a duplicate email is accepted and documented.
- Unsubscribe links carry an HMAC-signed token (`base64url(email).hmac`) verified with a constant-time compare. The signing secret must be required, not defaulted.
- Respect provider rate limits (a short delay between sends, batches of at most 100 for bulk).

### 4.25 Shop pages, checkout and Google Shopping

Rules from published research (Baymard Institute on checkout, Google Merchant Center on free product listings), adopted by the owner on 2026-10-15. **Not yet checked in any project:** each project checks itself against this list and logs what it misses in `docs/TECH_DEBT.md` (the same exception to section 8 as 4.24). Every visible wording is still the owner’s to approve (directive 14).

**Checkout** (Baymard: about seven in ten shoppers leave after adding to the cart; most reasons are fixable)
1. Buying never needs an account. Guest checkout is the first and most visible choice; signing in is offered, not demanded.
2. Delivery is shown as a date range (“Delivery 18–21 Oct”), not as a speed (“3–5 working days”).
3. Every field is marked: required ones and optional ones alike.
4. Rare fields (a second address line, a company) sit behind a small link, not on the form.
5. Each error names the exact problem and the fix (“A PIN code has 6 digits”), never “invalid”. The checks come from the one patterns module (4.20).
6. A field a shopper may hesitate over says why it is asked (the phone: “for the courier to reach you”).
7. Quantity in the cart is changed with minus and plus buttons.
8. A password rule asks for a length and nothing more (8 characters).

**Google Shopping** (Merchant Center’s product data rules; a product that breaks one is refused)
9. Price and stock are the same on the product page, at checkout and in the `Product` JSON-LD, all read from the one record (4.20); the price stays on the page when the product is out of stock.
10. Prices include the tax the country requires (GST in India).
11. Product photos show the real product, at least 500 by 500 pixels, with no text, watermark, border or placeholder.
12. Every product names its brand. A barcode (GTIN) or part number (MPN) is given only when it is real, never made up.

### 4.28 Ready to trade: before a site takes its first payment

A checklist for every site that sells, added 2026-10-15. **Targets until a project meets them;** each project lists what it lacks in `docs/TECH_DEBT.md`. The laws named are India’s, where all our businesses trade today; a site selling elsewhere adds that country’s.

**The law**
- Packaged goods: every product page shows the country of origin, the MRP, the net quantity, the maker’s or packer’s name and address, the best-before date where it applies, and the customer care contact (Legal Metrology (Packaged Commodities) Rules; Consumer Protection (E-Commerce) Rules 2020). They are fields of the product record, shown on the page and in the `Product` schema.
- A Grievance Officer is named, with contact details, on the Contact page and in the Terms.
- A numbered GST invoice for every order once the business is registered (GSTIN, HSN code per item, the tax split), sent with the order email.
- The Privacy page meets the Digital Personal Data Protection Act 2023: what is collected and why, how to see or delete it, and whom to write to.
- Nothing invented: no made-up reviews, ratings, stock counts or countdowns.

**Mail that arrives**
- SPF, DKIM and DMARC set for the domain, covering every service that sends as it (the mailbox provider and the transactional sender), checked by sending to Gmail before launch.

**Knowing what happens**
- Visitor statistics without cookies, so no consent banner is needed; the Privacy page says which tool.
- The owner is emailed when checkout, a payment webhook, a courier booking or a page fails, from the server’s own log, with no outside script in the browser. **Built** (`lib/owner-alert.ts`, server errors through `instrumentation.ts` `onRequestError`): one email per kind per hour, taken with a database create so two servers send one; each server also remembers the hour’s alerts, so a flood costs one write per server per hour; nothing personal or secret in the text; never sent from the laptop’s copy or during a build, so a local test never emails for real. “Not found” and redirects never reach `onRequestError`.
- An uptime check on the home page and checkout that emails the owner, and counts a certificate error as down (the host renews certificates; a broken renewal is caught here).
- **Server logs are one line per event, written to be searched:** the time, the route, a request id, what happened and how long it took. Never a secret, a token or a person’s details (directive 2); an order is named by its id only.
- **A smoke test after every deploy:** the key health check, then the home page, a product, a verse and the checkout page each answer 200 on the deployed site. A failure is rolled back (4.29) before anything else is done.
- A restore drill before launch and twice a year: last night’s backup loaded into a scratch database, counts compared, the scratch copy deleted.

**Accounts**
- 2-step sign-in on every account that holds a key: Google, the domain registrar, the host, GitHub, the payment gateway, the email providers, the courier platform and the social accounts (4.18).
- **A key health check** kept in each project (`scripts/key-check.mts`): one harmless read-only call per outside service, printing only the setting’s name and whether the service answers, and whether each payment key is a test or a live key (by its public prefix). Run before every push and before launch. **The laptop and the test site never hold a live payment key** (directive 3); finding one is a stop-and-tell-the-owner event.

**Decided by the owner, written down before launch**
- The delivery charge (flat, or free above an amount) and whether cash on delivery is offered; the return rule; how a refund is issued.
- Every product checked with the courier before it is listed: anything flammable, liquid or fragile has carriers that refuse it and packing rules.

### 4.59 Live stock, held units and booking the courier

Built and tested in a shop with a small stock (2026-12-12). Every number below was the owner’s choice there; keep the shape, choose the numbers per project.

**Units held while a buyer pays**
1. Pressing Pay holds the units for a short time (10 minutes) on the product record, as a list of `{ order, units, until }`; what can be sold is the stock less every running hold. The payment window is given the same timeout, so nobody pays for units that went back on sale.
2. The hold is given back at once when the window is closed unpaid (the provider’s dismiss callback) and when the page is left with it open (`pagehide`, the one leaving event phones fire reliably), sent with `fetch(..., { keepalive: true })` so it survives the page closing. A release route checks the order’s own random token in constant time, answers a wrong token as “not found”, and releases only an order still unpaid. A hold that is never released ends by itself.
3. **The buyer’s own earlier hold never blocks them.** The browser remembers its last unpaid order and token; pressing Pay again sends them, and the server swaps that hold for the new one in one transaction instead of counting it against the buyer.
4. A cancel made inside the provider’s window (a declined UPI request, “Retry”) keeps the window open, so the hold stays until it is closed or runs out. Say so to the owner; it is not a fault.
5. A paid order turns its hold into a sale in the webhook’s transaction (4.6); stock falls, and the product switches to sold out at 0.

**Stock that moves in real time on every open page**
6. Cached shop pages are rebuilt the moment stock changes: the payment webhook and a restocking refund rebuild the product page, its category and the home page (`revalidatePath`) and drop the kept product list (`revalidateTag(tag, { expire: 0 })`). Forgetting the tag leaves rebuilt pages reading the old list for up to its cache time.
7. **A change made outside the site** (a script, an import, the agent’s spreadsheet) cannot reach the site’s cache, so the script calls a refresh route on each site afterwards (`POST`, the site’s own job secret, 404 to anyone else) that rebuilds every shop page. A site without the route yet reports “not reached” and refreshes within its cache time.
8. Every open shop page also asks one route for the live count of every product it shows, in one call (a list of slugs, each checked for shape, at most a fixed number), when it opens, every few seconds while it is on screen (3 s; none while the tab is hidden) and at once when it is looked at again. The answer is the units free to sell, less running holds; 0 for anything hidden, switched off or unknown. Every part of the page that shows a count (cards, “Only N left”, Add to cart) reads one shared store, so they always agree.
9. **The host shares that answer for a moment** (`Cache-Control: public, max-age=0, s-maxage=2`) and pages ask with their slugs in one sorted order, so a crowd on one page costs about one database read of each product every 2 seconds, not one per visitor. The rate limit is worked out from the polling interval (two tabs’ worth), not typed.
10. Live counts go both ways: the last free unit gone turns a card and Add to cart into Notify me; units back (a restock, a hold ended) turn a sold-out card buyable again. A 0 makes a card sold out only if it was shown on sale: the route answers 0 for a product not yet on sale too, and treating that 0 as sold out wrote “Out of stock” over “Coming soon”. Until the server answers, the page shows what it was built with. The server still checks at Pay; the live count only keeps the page honest.

**Booking the courier, box by box**
11. A product that is sold already boxed and ready to ship is listed as its own box: the box at the product’s outer size, no wrapping space, the product’s weight being the packed weight. The site then books one parcel at that size and weight.
12. A courier booking describes one box. **An order of several boxes needs a multi-piece booking** (one booking, several boxes, delivered together; not every courier offers it), or one booking per box (each its own tracking, arriving separately at times). Until the courier confirms multi-piece, a shop can cap an order at one box with **one limit, written once** (`ORDER_PACKS_MAX`), read by the cart (the plus stops there and says why in the pop-up), the product pages and the server, which refuses more whatever the browser sends; a test pins its value so removing it is a one-line change.
13. Bookings from anywhere but the live site go to the courier’s test system (a setting only the live site’s env file holds), so test orders book without a rider. **Test and live often share one database:** a test order sells real stock; the agent puts it back after each test order and says so.

