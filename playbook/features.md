<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/features.md. -->

# Playbook topic: Feature catalogue

Read this file before building a feature (check whether a project already built it), and starting a project. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

---

### 4.43 Feature catalogue: what our projects have built, to reuse

The rule: **every feature built in any project is written here in generic form** (section 8), so a later project copies it instead of starting over. One line per feature: what it does and where its full rules are. Which project holds the working example is in `owner/EXAMPLES.md`. A feature with a section of its own points to it; a smaller one is described here in a few lines.

| Feature | What it does | Rules |
|---------|--------------|-------|
| Back button | Header arrow that never leaves the site: the previous page when it is the site’s own, else one level up | 4.42 |
| Pictures made once, served as site files | Every size made at build and on admin save, under the page’s own address | 4.39, 4.40 |
| Skeletons | The page’s own shape in quiet blocks while something truly waits | 4.35 |
| Bin | Deleted things restorable for 30 days | 4.29 |
| Search figures on the admin home | Google and Bing as one plain-words figure | 4.33 |
| Spreadsheet export | Orders and waiting lists to CSV, safe against formulas | 4.29 |
| Failure alerts | One email per kind of failure per hour | 4.28 |
| 3D floating gallery | The site’s works floating on a sphere round its logo on the home page, turned by dragging | 4.43, 4.16 |
| Error screen | The site’s own screen when a page fails | 4.21 |
| Short links | A short address that forwards to one page | 4.4 |
| Cart tab | A small solid tab on the screen’s edge while the cart holds something | below |
| Quantity counter | Minus, count and plus that replaces Add to cart, with big halves to press | below |
| Product photo strip | One square photo at a time, swiped, turning by itself | below |
| Glossary cards | A dotted word that shows its meaning in a small card | below |
| Address from the PIN code | City and state filled from the postal code, never typed | below |
| Pop-up message | One short message after anything a visitor does, the same everywhere | below |
| On and off switch | One switch in place of every checkbox | below |
| Deleted account, kept orders | Orders keep a customer number and lose the person’s details | below |
| Busy button | A pressed button shows one small spinner and keeps its size | below |
| Account page with parts | One page, a menu of parts, each opened in place by the address | below |
| Shop dashboard | Figures, a sales chart, stock and best sellers on the admin home | below |
| Account settings layout | A side menu and settings rows on a computer | below |
| Mail links | An email address on the page opens the mail app | below |
| Product page guide | Meaning, how to use, care, questions, pūjās and “often bought with”, each only when filled in | below |
| Arrival date on a product | A PIN code box on the product page answering with the courier platform’s own delivery day | below |
| Delivery area | Only the PIN codes on the owner’s list, chosen by courier price | below |
| Share a product | The phone’s share menu, or WhatsApp on a computer, with the short link | below |
| Shipping label | The courier’s label made at booking, one click to print from the admin or the owner’s order email | below |
| Box choice | The owner lists their boxes once; each order ships in the smallest that holds it | below |
| Stock holds | Units set aside for 10 minutes while a buyer pays, so the last one is never sold twice | below |
| Back in stock | One email to each person who pressed Notify me, when the product is on sale again | below |

**Cart tab** (`components/cart-bar.tsx`, `components/count-up.tsx`). After Blinkit’s.
- Shown on every page while the cart holds something, except the checkout and while the cart is open; slides in with the first item, out when the cart empties, at one height on every page (just above where a pinned Add to cart sits, read from one CSS variable).
- Only its mark shows. **With a mouse, hovering slides it open** and it slides back a short moment (about 0.3 s) after the mouse leaves, so a pointer passing its edge does not make it flicker, and one click opens the cart; the keyboard’s focus (only a visible focus, `:focus-visible`, which a tap never sets) does the same. Only a real mouse counts (`pointerType === "mouse"`): a touch screen sends pointer events too. **On a touch screen** a first press slides it open to show the item count, the total and “View Cart”; a second press opens the cart. One pure rule decides every case, with its test; a press anywhere else closes it again, except on the controls that change the cart (marked with a data attribute), so a shopper can add and watch the total.
- The total runs to its new value in half a second, on a timer, not on animation frames (a hidden tab or pane runs no frames, and the number would stick). It is the only control that opens the cart; adding never opens it.
- Always opaque; no hover fade on a phone (Tailwind’s `hoverOnlyWhenSupported`).
- Wider screens: **the mark never leaves the screen**. As the tray opens, the tab is pushed left with the tray’s edge, at the tray’s own duration and curve, and rides there 1px clear of its hairline, above the dimmed page; pressed, it closes the cart, and it rides back to the screen’s edge as the tray shuts. One value holds the tray’s width (a CSS variable both read), so the tab always lands exactly on the edge. While it rides, the tab is clipped to its mark (`clip-path`), so its count and total never lie over the tray; that part is past the screen’s edge whenever the clip comes on or off, so nothing is seen to jump. No second handle inside the tray: one mark that moves reads as pushed, where a mark that hides and another that appears reads as a swap. A phone’s tray fills the screen: there the tab is pushed on past the screen’s left edge with the tray’s edge and rides back in with it (the tray’s width taken as the smaller of its own and the screen’s), so the motion is the same at every width.
- Every total on the site (the tab’s, the tray’s, the checkout’s bill and its Pay button) runs to its new value through the one counting hook, never a second copy; the amount charged is always the server’s.

**Quantity counter** (`components/quantity-counter.tsx`, `components/product-actions.tsx`). After Blinkit’s.
- Once a product is in the cart, Add to cart becomes a solid minus, count and plus. The whole box is two buttons, the left half taking one away and the right half adding one, with no visible join: a thumb cannot miss. The count lies over them and lets presses through. Taken to none, the line leaves the cart.
- Add to cart and the counter have exactly the same size, so nothing around them moves; only the words fade in (150 ms, opacity, under `motion-safe`).
- The same control can be drawn in more than one place (a strip pinned to the screen’s foot and a box in the page); both read the one cart, so they always agree.
- Where both are drawn (wider screens), the box in the page runs the width of the column beside it, and the pinned one steps aside while a quarter or more of the box in the page is in sight: it waits below the screen and slides up (200 ms, `transform` only, none where the device asks for less motion) once three quarters of that box have gone, above or below. An `IntersectionObserver` on the box in the page decides, with the fixed header’s height (read from the page, never typed) taken off the top, since what lies under it is not seen; until it has answered, the pinned one waits below, so it slides in rather than flashing away; while it waits it is `inert`, so a keyboard never reaches its hidden buttons. A hidden browser tab runs no observer, so check it with the page on screen.
- **Never above the keyboard**: an iPhone lifts every bar fixed to the foot of the screen above its on-screen keyboard, and a page cannot stop it. So while a typing box has the focus on a touch screen (`pointer: coarse`; a pressed box such as a checkbox or button does not count), every such bar (the pinned strip, the cart tab) is hidden at once, with no transition, and made `inert`; it comes back about 350 ms after the box is left, once the keyboard has slid away, and stays hidden when focus moves straight to the next box. The keyboard covers that spot anyway, so to the eye the bar never moved. A computer is untouched. Check it with a real tap, not a scripted `focus()`: a background browser pane fires no focus events for one.
- On a product card it is smaller: a plus, with the count sliding out from behind it; pressing the count takes one away.
- **The stock is the only limit**: each cart line carries how many were left when it was added, renewed each time it is added again, and the plus is never greyed out; a press past the stock holds the line there and says so in the one pop-up (“Only 4 of Brass lamp left.”). A line saved before lines carried the stock is held only to a far sanity ceiling (999) and its message names that ceiling, never a false count. The server checks the merged lines against the real stock again before taking money, with the same words, from one home (`lib/cart-item.ts`).

**Product photo strip** (`components/product-gallery.tsx`).
- One square photo at a time in a sideways strip (CSS scroll snap, sideways only), swiped on phones, with small photos to choose from wider. No dots.
- Each photo stays 3 seconds, then the next slides in; a touch rests the strip for 9 seconds. Still where the device asks for less motion.
- No bounce past the first or last photo (`overscroll-behavior-x: none` on every sideways row, set once in the stylesheet).
- An item in a sideways row snaps sideways only (`scroll-snap-align: none start`); Tailwind’s `snap-start` snaps both ways and makes the row a vertical stop if the page ever snaps.

**Web address filled from the name** (2026-12-05). In the admin’s form for a new product or category, the web address box fills itself as the name is typed, by the one rule the server also uses when the box is left empty, so they never differ: marks dropped (“Pūjā” to “puja”), signs read as words (`&` “and”, `+` “plus”, `@` “at”, `%` “percent”, `₹` “rs”), apostrophes joining rather than splitting a word (“Kṛṣṇa’s” to “krsnas”), lower case, hyphens, cut to the limit without a trailing hyphen. Once the owner types an address of their own it is kept; emptied, it follows the name again. The rule lives in a small pure file with a test, imported by the form and the server. A line under the box says, a moment after typing pauses, whether the address is free or which record holds it, through an admin-only server action that reads the same record the save would write and writes nothing; what needs no database (nothing typed, a reserved word, no letters) is said at once, and an answer that comes back for an address since changed is dropped. The save refuses a taken address in the very same words, from one function.

**Admin closed, changes through the agent** (2026-12-05). When the owner sets the admin aside to finish later, it is closed by one yes-or-no switch in one file, never by deleting it: the outer guard answers the ordinary 404 to everyone (the owner’s own valid session included), the session reader counts no session (so every page and server action refuses, even with an old cookie), the sign-in into the admin refuses, the account page offers no way in, and emails that link into the admin leave those links out. The admin’s tests keep running against an open admin by standing in the switch; one test file proves the closed one. Meanwhile the agent makes the owner’s changes through a temporary checklist in `docs/` (so every session on every computer finds it) and a runner that loads the admin’s own code under Node (a small module hook maps the `@/` alias and stands in for `server-only` and the framework’s cache refresh): the same schema checks, the same address check, the same save functions and the same change log, under a name that tells the agent’s changes from the owner’s. Dry run by default, printing the change in the change log’s words; a write only after the owner’s yes, backing the record up first and reading it back. Never orders or money by script. When the admin opens, the switch flips and the checklist and runner are deleted.
