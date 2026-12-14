# {{PROJECT}} project profile

**This file defines the project boundary.** Only the resources below belong to this project. Do not touch any other Firebase project, Netlify site, Razorpay account or Resend domain.

## Identity

| Item | Value |
|------|-------|
| Name | TODO |
| What it is | TODO |
| Repo folder | {{PROJECT}} |

## Environments (the only place real domains are written)

| Environment | Domain | Host | `NEXT_PUBLIC_SITE_URL` | `NEXT_PUBLIC_INDEXABLE` |
|-------------|--------|------|------------------------|-------------------------|
| Test | TODO | Vercel | set to the test domain | not set |
| Live | TODO | TODO (Netlify or Vercel) | set to the live domain | `true` |

Never write these domains anywhere else (playbook 4.14). Set the env vars on each hosting site separately. Test sites use test keys only.

## Host-specific parts

TODO (anything that works on only one host, and what the other host does instead, playbook 4.15)

## Allowed cloud resources

| Service | Allowed resource | Where it is pinned |
|---------|------------------|--------------------|
| Firebase project | TODO | .firebaserc and a hard check in the server init |
| Hosting (test and live) | TODO | |
| Payments (Razorpay) | TODO | |
| Email (Resend) | TODO | |
| Search Console | This project reads only its own live domain’s property (playbook 4.30): TODO. Access through this project’s own Firebase service account, added to that one property as a restricted user, with the Search Console API on in this project’s Firebase project. | `FIREBASE_CLIENT_EMAIL`, `FIREBASE_PRIVATE_KEY` |
| Bing Webmaster Tools | This project uses only its own live domain in the owner’s one Bing account (playbook 4.30): TODO. The key reaches every site in the account, so the code keeps to this one (working example in `_playbook/owner/EXAMPLES.md`, playbook 4.30). | `BING_WEBMASTER_KEY` |

## Environment variables (names only, never values)

TODO

## Commands

TODO

## Owner conventions for this project

TODO
