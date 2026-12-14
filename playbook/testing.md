<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/testing.md. -->

# Playbook topic: Tests

Read this file before writing or changing tests, and after fixing a bug. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

---

### 4.45 The tests every project keeps

The rule: **every kind of test a project has is written here, and the list is kept up to date** as projects add more (section 8). The tests run in seconds before every commit, against stand-ins for the database and for the payment, courier and email services (4.20), so nothing real is touched. They prove the site’s own logic; they never replace one real test order on the test site (4.29).

| Kind | What it proves, for example |
|------|-----------------------------|
| Who may see what | A signed-out visitor reads nothing personal; a signed-in person reads, changes and deletes only their own records; an unconfirmed email opens nothing; the admin answers only its allowlist |
| Money | The server sets every price; a forged, repeated, mismatched or second payment ships nothing twice and parks the money for a refund; stock falls once |
| What the browser sends | Every request is checked for shape and size; a field the server owns, sent by the browser, is dropped; a made-up id or a path with a slash is refused |
| Limits | Too many requests are refused; a cart line can never go past what is left in stock, in the browser or on the server; a line saved before lines carried the stock is held only to the far ceiling and never claims a count |
| Addresses and redirects | A short link leads only to the site’s own pages; every link label matches its address; the back button never leaves the site |
| Delivery | A PIN code no courier reaches is refused before money is taken; city and state come only from the PIN code; a booking resumes where it stopped |
| People’s data | Deleting an account removes everything kept about the person; orders keep only the customer number, at once when closed, later when open; a forgotten order never joins a new account; the daily clearing stays within its batches |
| Stages | Every move an order’s money may make is in one table and no other is allowed; a booking still waiting is closed when its order is sent by hand or refunded; “try again” is refused while a run holds the work; a claim left by a run that died is marked unknown |
| Emails and jobs | An email is owed exactly once per order and kind; a failing job is tried again and stops after its limit; a batch of more than 500 writes is split |
| Names and words | Every stored name is lowercase with hyphens; IAST words are found; curly quotes in prose; dates in one time zone |
| Pages | Every page has its own title and description; every text colour is readable on its background; skeletons only where a visitor truly waits; the built pages pass the page audit (4.26) |

- **A bug fixed gets the test that would have caught it** (4.20), and a new kind of test is added to this table in the same change.
- **What tests cannot prove, said plainly** (directive 8): that a real provider answers as its guide says, that a page looks right, and the whole path from cart to delivered parcel. Those are a look in the browser (4.31) and one real test order (4.29).
