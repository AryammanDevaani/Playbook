<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/apis-and-backends.md. -->

# Playbook topic: APIs, services and webhooks

Read this file before designing or changing an API that other code calls (a phone app’s server, a public API, a service between two of our programs), before sending or receiving webhooks, and before adding a background worker or queue. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

This file is **reference**: rules taken from standards and the official documents named under “Sources”. A website’s own API routes also follow `architecture.md` and `security.md`.

Last checked: 2026-12-02.

---

### 4.49 APIs, services and webhooks

**Designing the API**
1. **Write the contract first.** The requests and responses are described in one schema (OpenAPI for HTTP, or zod schemas exported to OpenAPI), kept in the repository, and the server checks every request against it (the website rule “zod on every request body” is the same rule). Clients and tests are generated from, or checked against, that one schema.
2. **Plain HTTP and JSON unless there is a reason.** Resources are nouns (`/orders/{id}`), methods mean what HTTP says: `GET` reads and never changes anything, `POST` creates, `PUT` replaces, `PATCH` changes part, `DELETE` removes. GraphQL or gRPC only when the clients really need them, written down in `docs/DECISIONS.md`.
3. **Status codes are honest:** 200 or 201 for success, 400 for a bad request, 401 when not signed in, 403 when signed in but not allowed, 404 when not found (also used instead of 403 where saying “it exists” would leak), 409 for a conflict, 422 for valid JSON with wrong values, 429 when rate-limited, 5xx only for our own faults.
4. **One error shape everywhere**, the Problem Details format of RFC 9457 (`type`, `title`, `status`, `detail`) or a project-wide equivalent, with a code the client can act on. Never a stack trace, a query or an internal name in a response (4.40).
5. **Lists are paged from the start** with a cursor (`?cursor=…&limit=…`), a maximum page size and a stable order; offsets get slow and skip rows as data changes.
6. **Times in UTC ISO 8601, money in minor units with a currency, IDs as strings** (4.48).

**Changing an API without breaking its users**
1. Adding a field or an endpoint is safe; removing, renaming or changing the meaning of one is a breaking change.
2. A breaking change gets a new version (`/v2/…`, or a version header) while the old one keeps working for a stated time, announced to its users with a `Deprecation` and `Sunset` header and a date.
3. **Phone and desktop apps stay installed for years.** An API that an installed app calls is never broken for it: the old version keeps working, or the app is told by the server to update (4.50).
4. Clients ignore fields they do not know, so the server can add them freely.

**Safety**
1. **Every endpoint checks who is calling and what they may do**, on the server, for every record (the record belongs to them, or their role allows it). Checking only that someone is signed in is the most common API hole (OWASP API Security Top 10, “broken object level authorization”).
2. **Rate limits on every endpoint**, tighter on sign-in, sign-up, password reset and anything that sends a message or costs money (4.18).
3. **Request bodies have a size limit**, and lists, strings and numbers in them have limits too.
4. Tokens: short-lived access tokens, sent in the `Authorization` header (an app) or an `HttpOnly`, `Secure`, `SameSite` cookie (a browser); refresh tokens that rotate; nothing sensitive in a URL, where logs and history keep it.
5. API keys for other businesses are stored hashed, shown once, scoped to what they need, and can be revoked.
6. CORS allows only the origins that need it, never `*` with credentials.

**Doing things twice, safely**
1. **A request that creates or charges takes an idempotency key** (an `Idempotency-Key` header the client makes once per action); the server stores the key with the result, and a repeat returns the same result without doing the work again.
2. **Webhooks received:** check the signature on the raw body before anything else, reject old timestamps, reply 2xx quickly, then do the work from a queue; handle the same event arriving twice or out of order, using the event ID (4.6).
3. **Webhooks sent:** sign each one (an HMAC of the body and a timestamp, with a secret per receiver), retry with growing waits for a day or more, and let the receiver see and replay failed deliveries.

**Background work**
1. Anything slow (email, images, reports, calls to other services) runs outside the request, from a queue or a scheduled job (4.8), so the person is not kept waiting and a failure can be retried.
2. Every job is safe to run twice, records its result, and tells someone when it gives up.
3. **Timeouts on every outgoing call.** A call to another service without a timeout can hang the whole server.

**Running it**
1. A health endpoint (`/health`) that says whether the service and its database answer, without leaking detail.
2. Logs with a request ID that the response also carries, so a user’s report can be found (4.48).
3. The API’s documents (made from the schema) are published for whoever calls it, with an example for every endpoint.

**Sources:** RFC 9110 (HTTP semantics); RFC 9457 (Problem Details); RFC 8594 and RFC 9745 (Sunset and Deprecation headers); the IETF Idempotency-Key header draft; OWASP API Security Top 10 (owasp.org/API-Security); the OpenAPI Specification (spec.openapis.org); Standard Webhooks (standardwebhooks.com).
