# Recorded decisions

Product decisions by date, oldest first. A later decision wins over an earlier one and over any milestone spec written before it.

## 2026-11-29

Scope

- "Updating" the project means redesigning the API contract and closing the security gaps. Framework versions are current and are not changed, apart from patches.
- The API stays on Rails; it is not rewritten in another language.
- Production is treated as live: existing data is kept through migrations. Routes may change freely, because the web app and the API are deployed together; users signing in again once is acceptable.
- The hybrid mobile build (Cordova) and its SMS scripts are removed. The web app is a browser application only.
- This plan covers the API and the web app. It leaves the contract ready for the native apps (generated Kotlin and Swift clients) and builds no native screens. (Replaced on 2026-12-03.)

Permissions (built in Milestone 1)

- Permissions come from the sign-in token, never from a user id sent by the client.
- Root: everything, in every synagogue, including user types.
- Admin: its own synagogue: its users, its services, the answers to them, and the synagogue's details.
- User: sees the services of its synagogue, edits its own profile and password, and answers only for itself.
- Nobody changes their own role or synagogue. An Admin (within its synagogue) or Root does.

Accounts (Milestone 2)

- A person who registers chooses their password; the server always gives them the User role.
- Registering a synagogue creates the synagogue and its Admin in one operation. (The single operation was built in Milestone 1; the chosen password is Milestone 2.)
- A user created by an Admin receives an email with a link to set their password.
- "Forgot my password" sends a single-use link; it no longer emails a new password.
- Accounts that still have the initial password must change it at their next sign-in. (Replaced on 2026-12-03, "Milestone 2".)

Sessions (Milestone 2)

- An access token lasts 15 minutes. A refresh token lasts 30 days, rotates on use, and is stored in the database.
- Signing out ends the session on the server. Changing a password revokes that user's sessions.
- The native apps keep the refresh token in the Keystore (Android) and the Keychain (iOS).

Contract (Milestone 3)

- Routes live under `/api/v1`, are REST and nested (for example `/api/v1/synagogues/{id}/prays`, `/api/v1/prays/{id}/attendance`). The old routes are removed in the same deployment.
- JSON stays in `snake_case`.
- One error format: RFC 9457 (`application/problem+json`), with validation errors per field.
- Pagination with `page` and `per_page`, on users and services only.
- Dates in ISO 8601 UTC; the time zone is a parameter named `timezone`.
- The OpenAPI file is written by hand and lives in the repository. The API's tests check real responses against it. The web app's client is generated from it and replaces the hand-written one.

Reminders (Milestone 4)

- Until the native apps exist, an Admin reminds members by email: the server sends it to the active users of the synagogue, using the synagogue's default message.
- Email is sent in the background.

Files

- The file endpoints are not part of the contract. The table and the stored files are kept; the endpoints were removed in Milestone 1 and return only with a concrete use.

Engineering choices recorded with them

- Background jobs run on Solid Queue in the same PostgreSQL database; no other service is added to the deployment.
- Push notifications, including device registration, are outside this plan and are done with the native screens. (Replaced on 2026-12-03.)
- Work is delivered one milestone per pull request, each with its tests passing before the next starts.

## 2026-12-03

The product was redefined with the maintainer. Two decisions of 2026-11-29 are replaced: native screens and push notifications are no longer outside the plan.

Product

- The plan ends with native Android and iOS apps published in the stores in place of the hybrid ones, not with generated clients alone. (Replaces "builds no native screens", 2026-11-29.)
- The product is for any synagogue and is paid: a subscription per synagogue that covers everything, after a trial period. There is no free plan. Members never pay.
- The synagogue pays on the web, with Stripe. There are no purchases inside the apps.
- A reminder can reach a member four ways: a push notification, an email, an SMS sent by the server, and an SMS sent from the administrator's own phone. (Replaces "push notifications are outside this plan", 2026-11-29. Email, decided on 2026-11-29 as the bridge until the native apps exist, stays as one of the four.)
- New capabilities in the plan: recurring services, automatic reminders, and the product in several languages.
- Languages: English, Spanish, and Hebrew.
- Order of delivery: the safe API and renewed web app first; then the native apps with what the product does today, plus push; then recurring services and automatic reminders; then the subscription and SMS from the server; then the languages.

Engineering choices recorded with them

- The native apps keep every user-visible text in their resource files from the first screen, so that Release 5 translates them instead of rewriting screens.
- A milestone that needs a new external account (Firebase, Apple Developer, Google Play, Stripe, an SMS provider) is built with the maintainer, never unattended.

Milestone 2 (accounts and sessions), decided in its preparation pass the same day

- The initial password stops working when Milestone 2 is deployed. Whoever tries to sign in with it is told that their password must be renewed and is sent a password link; only the owner of the email chooses the new password. (Replaces "must change it at their next sign-in", 2026-11-29: with that rule, anyone who knew a member's email could sign in first and choose the password.) An account whose email is not its owner's is corrected by its Admin, who then sends the link.
- A password has at least 8 characters, with no rules about the kinds of characters, and is never `123456` or the member's own email.
- A person who registers, as a member or with a new synagogue, chooses their password in the form and is signed in when it is done. The welcome email carries no password. The email address is not verified before the account works.
- A member added by an Admin or Root receives an invitation: an email with a password link valid 7 days. Until they use it they cannot sign in, the member list shows them as "Invited", and the Admin can resend the invitation. A member whose invitation expired can also get a new link from "Forgot password".
- Every other password link is valid 2 hours. A link works once, and sending a new one cancels the older ones. Choosing a password through a link ends every session of that member and takes them to the sign-in page.
- Nobody sets another member's password, neither Admin nor Root. They send a password link instead; the member's current password and sessions stay valid until the link is used.
- Changing one's own password asks for the current one, ends the member's other sessions, and keeps the session it was done from.
- "Forgot password" answers the same whether the email has an account or not. The route that said whether an email is registered is removed. Registration still says when an email is taken.
- Sign-in and "forgot password" accept 10 attempts per 3 minutes from one address; after that, "Too many attempts".
- Signing out ends the session of that device only. There is no list of sessions and no "sign out everywhere"; a password change is what ends the others. A member who uses the product at least once every 30 days does not type their password again. Deactivating or deleting a member ends their sessions at once.
- Installed copies of the hybrid app stop working when Milestone 2 is deployed, not at Milestone 3 as the plan said: they cannot renew a 15-minute session or send a password when registering. Accepted; the old sign-in is not kept beside the new one. Their users use the web app in the phone's browser until Release 2.

Engineering choices recorded with them

- Password links are signed tokens that die when the password changes or a newer link is sent; there is no table of links.
- Each sign-in is one row; the refresh token is stored only as a digest. A replaced refresh token presented again after 60 seconds ends the session.
- The web app keeps both tokens in `localStorage`, the same refresh mechanism the native apps will use.
