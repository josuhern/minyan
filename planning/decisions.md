# Recorded decisions

Product decisions by date, oldest first. A later decision wins over an earlier one and over any milestone spec written before it.

## 2026-11-29

Scope

- "Updating" the project means redesigning the API contract and closing the security gaps. Framework versions are current and are not changed, apart from patches.
- The API stays on Rails; it is not rewritten in another language.
- Production is treated as live: existing data is kept through migrations. Routes may change freely, because the web app and the API are deployed together; users signing in again once is acceptable.
- The hybrid mobile build (Cordova) and its SMS scripts are removed. The web app is a browser application only.
- This plan covers the API and the web app. It leaves the contract ready for the native apps (generated Kotlin and Swift clients) and builds no native screens.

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
- Accounts that still have the initial password must change it at their next sign-in.

Sessions (Milestone 2)

- An access token lasts 15 minutes. A refresh token lasts 30 days, rotates on use, and is stored in the database.
- Signing out ends the session on the server. Changing a password revokes that user's sessions.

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
- Push notifications, including device registration, are outside this plan and are done with the native screens.
- Work is delivered one milestone per pull request, each with its tests passing before the next starts.
