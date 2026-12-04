# Milestone 2: Accounts and sessions

Status: Prepared 2026-12-03, checked against `main` at `bdd797c`.

Release: 1. Built unattended. It touches sign-in, tokens, and passwords: the breaker runs, and the maintainer merges.

## Goal

Nobody has a password they did not choose, and a session expires and can be ended.

## Context

### Decisions

`planning/decisions.md`, sections 2026-11-29 ("Accounts", "Sessions") and 2026-12-03 ("Milestone 2"). The later section wins; in short:

- The initial password (`123456`) stops working when this is deployed. Whoever tries it is sent a password link.
- A password has at least 8 characters, no composition rules, and is never `123456` or the member's own email.
- A person who registers (as a member, or with a new synagogue) chooses their password and is signed in at once. The email is not verified.
- A member added by an Admin or Root receives an invitation (a password link valid 7 days) and cannot sign in until they use it. The member list shows them as "Invited" with "Resend invitation".
- Every other password link is valid 2 hours. A link works once, and a newer link cancels the older ones.
- Nobody sets another member's password. An Admin or Root sends a password link instead.
- Changing one's own password asks for the current one and ends the member's other sessions.
- "Forgot password" answers the same whether the email exists or not. `GET /checkEmail` is removed. Registration still says when an email is taken.
- Sign-in and "forgot password" allow 10 attempts per 3 minutes per address.
- Access token of 15 minutes; refresh token of 30 days, rotating, stored in the database. Sign-out ends that device's session only. Deactivating or deleting a member ends their sessions at once. There is no list of sessions.
- Installed copies of the hybrid app stop working at this deployment. Accepted.

### What exists today (checked in the code)

- `User::DEFAULT_PASSWORD = "123456"` is given to every account by `UsersController#create` and `SynagoguesController#register`; `ExampleMailer#sample_email` mails it. `test/fixtures/users.yml` and `db/seeds.rb` use it.
- `UsersController#forgot_password` writes a random password, mails it (`PasswordMailer`), and answers 404 for an unknown email. `#check_email` says whether an email exists; only `pages/public/add-synagogue.ts` calls it.
- `UsersController#update_password` (`POST /updatePassword`, `id` and `newpassword`) lets a member set their own password and an Admin or Root set a managed member's, with no current password and no minimum.
- `JsonWebToken.encode` signs HS256 tokens that last 99 years; `AuthenticateUser` puts `user_id`, `user_type_id`, `synagogue_id` in them; `AuthorizeApiRequest` accepts the token raw or after `Bearer` and requires an active user.
- The web app keeps the token in `localStorage` under `ngStorage-currentUser` and sends it raw (`core/auth.ts`, `core/auth.interceptor.ts`). `core/navigation.guard.ts` sends every first page load to the home page, so a link from an email cannot open a page today. The router uses hash URLs (`withHashLocation`).
- Mail is sent with `deliver_now`. Production serves the web app and the API from one origin (`Dockerfile`), and mail links use `APP_HOST`.
- `ActionController::API` includes `rate_limit`, and `ActiveRecord` has `generates_token_for` (both verified in the running container). No gem is added.

### Design check

- **Sign-in, tokens, sessions**: all of it. `JsonWebToken`, `AuthenticateUser`, `AuthorizeApiRequest`, the web app's `Auth`, interceptor, and guard change; a `Session` model and `SessionsController` are new.
- **Permission rules**: unchanged, and reused. One new managed action (`POST /users/:id/password_link`) goes through `User#manages_user?`. Setting another member's password is removed.
- **API contract**: the routes in "Tasks" change, with `api.ts`, `models.ts`, and the pages that use them. Paths keep today's style; Milestone 3 moves every route under `/api/v1`.
- **Outgoing email**: one mailer, `AccountMailer`, replaces `ExampleMailer` and `PasswordMailer`. Still `deliver_now`; background delivery is Milestone 4.
- **New pieces**: table `sessions`; two columns on `users`. No background job, gem, or npm package. The migrations only add; none alters or drops a column.

### Engineering choices

- **Password state**: `users.password_set_at` (datetime, null). Null means the member never chose a password: an invited member, or an account that still has the initial password. The JSON of a user exposes it only as `invited` (boolean).
- **Password links**: `generates_token_for`, no table. Two purposes: `:invitation` (7 days) and `:password_reset` (2 hours). Both embed the end of `password_salt` and `password_link_sent_at`, so a link dies when the password changes or a newer link is sent. Which purpose is sent depends only on the member: `password_set_at` null gives an invitation, otherwise a reset.
- **Sessions**: one row per sign-in. The refresh token is 32 random bytes (`SecureRandom.urlsafe_base64(32)`), stored only as its SHA-256 digest. Rotation keeps the previous digest: the previous token presented within 60 seconds of the rotation is refused without ending the session (two browser tabs refreshing at once); presented later, it ends the session (a stolen token).
- **Access token**: the same JWT with `session_id` added and 15 minutes of life. `AuthorizeApiRequest` requires the session row to exist, which makes sign-out and revocation immediate at the cost of one query per request. A token without `session_id` (every token issued before this milestone) is refused.
- **Web storage**: both tokens in `localStorage`, under a new key. The same refresh mechanism serves the web and, later, the native apps; a cookie would be a second mechanism for the web alone.
- **Rate limit store**: a dedicated `ActiveSupport::Cache::MemoryStore`, because the test environment's cache is a null store. The count is per server process.
- **End-to-end tests cannot read email** (the Playwright container reaches only the web app). Flows that need a mailed link are covered by integration tests, which read the link from `ActionMailer::Base.deliveries`; the end-to-end tests cover every screen up to and after the link.

### Next numbers

Last migration: `20200228020836`. New migrations use the timestamp of the day they are written.

## Tasks

### 1. Migrations

1. `add_password_state_to_users`: `password_set_at` (datetime, null) and `password_link_sent_at` (datetime, null). In the same migration, for every existing user: if the stored hash matches `123456`, leave `password_set_at` null; otherwise set it to the row's `updated_at`. No other column of an existing row changes.
2. `create_sessions`: `id` uuid, `user_id` uuid (not null, foreign key, `on_delete: :cascade`, indexed), `token_digest` string (not null, unique index), `previous_token_digest` string (null, indexed), `rotated_at` datetime (null), `expires_at` datetime (not null), timestamps.

### 2. Models and services

- `User`: `has_many :sessions, dependent: :destroy`. Remove `DEFAULT_PASSWORD`; add `INITIAL_PASSWORD = "123456"` used only to recognise it. Validate `password`, when given: length 8 to 72, not `INITIAL_PASSWORD`, not equal to the email ignoring case. `invited?` is `password_set_at.nil?`. Setting a password through any path of this milestone stamps `password_set_at`. `serializable_hash` also hides `password_set_at` and `password_link_sent_at`, and adds `invited`.
- `User#password_link_token`: stamps `password_link_sent_at` and returns the token of the purpose that fits the member. `User.find_by_password_link(token)` tries both purposes and returns the user or nil.
- A member created by an Admin or Root is saved with a random 32-byte password nobody learns, and `password_set_at` null.
- `Session`: `Session.start(user)` returns the row and the plain refresh token, with `expires_at` 30 days ahead. `Session.rotate(plain_token)` returns a new plain token and pushes `expires_at` 30 days ahead, or nil; it applies the 60-second rule above, and refuses an expired session or one whose user is not active. Deactivating a user (`active` changed to false) deletes their sessions.
- `JsonWebToken.encode` defaults to 15 minutes. `AuthenticateUser` and `AuthorizeApiRequest` change as described under "Engineering choices"; `ApplicationController` exposes `current_session`.
- One private helper builds the answer of every route that signs somebody in: `{ auth_token, refresh_token, expires_in: 900 }`.

### 3. Routes

Errors keep today's shapes: `{ "error": ... }` for refusals and the model's `errors` for 422 on a record. 401 for a missing, invalid, or expired access token stays `{ "error": "Not Authorized" }`.

| Route | Request | Answers |
|---|---|---|
| `POST /authenticate` (changed) | `email`, `password` | 200 with the three token fields. 401 `{ "error": { "user_authentication": "invalid credentials" } }` for a wrong password, an unknown email, an inactive member, and an invited member. 401 `{ "error": { "user_authentication": "password renewal required" } }` when the member is active, `password_set_at` is null, and the password sent is the initial password and matches the stored hash: a password link is mailed and no session starts. 429 `{ "error": "Too many attempts" }`. |
| `POST /session/refresh` (new, public) | `refresh_token` | 200 with the three token fields (a new refresh token). 401 `{ "error": "Not Authorized" }` for an unknown, expired, replaced, or missing token. |
| `DELETE /session` (new) | none | 204, and the session of the access token is deleted. |
| `POST /users` without a managing token (changed) | `user` with the profile fields, `synagogue_id`, `password` | 201 with the three token fields; the member is a User, active, `password_set_at` now; the welcome email is sent. 422 with the model's errors (taken email, missing synagogue, bad password). |
| `POST /users` with an Admin's or Root's token (changed) | as today; a `password` sent is ignored | 204; the invitation is mailed. Refusals as today. |
| `POST /registerSynagogue` (changed) | `synagogue`, and `user` with the profile fields and `password` | 201 `{ "synagogue": {...}, "auth_token", "refresh_token", "expires_in" }`; the welcome email is sent. 422 as today, and neither row is created. |
| `POST /forgotPassword` (changed) | `email` | Always 204. A password link is mailed only when the email belongs to an active member. 429 as above. |
| `POST /setPassword` (new, public) | `token`, `password` | 204: the password is set, `password_set_at` stamped, every session of the member deleted. 422 `{ "error": "This link is no longer valid" }` for an unknown, used, replaced, or expired token, or an inactive member. 422 with the model's errors for a bad password, and the link stays usable. |
| `POST /updatePassword` (changed) | `current_password`, `new_password` | Always the token's own account; an `id` sent is ignored. 204: password changed, every other session of the member deleted, the current one kept. 422 `{ "current_password": ["is incorrect"] }`. 422 with the model's errors for a bad new password. |
| `POST /users/:id/password_link` (new) | none | 204 and the fitting link is mailed (invitation or reset); the member's password and sessions are untouched. 404 unknown user. 422 `{ "error": "User is not active" }`. |
| `GET /checkEmail` | | Removed, with its action and tests. |
| `GET`/`PUT /users...` (changed) | | Every user in a response carries `invited`. |

Rate limit: `POST /authenticate` and `POST /forgotPassword`, 10 requests per 3 minutes per `request.remote_ip`, counted separately for each route.

Permissions of the routes that are new or changed:

| Route | Nobody | User | Admin, same synagogue | Admin, other synagogue | Root |
|---|---|---|---|---|---|
| `POST /authenticate`, `POST /session/refresh`, `POST /forgotPassword`, `POST /setPassword`, `POST /registerSynagogue` | allowed | allowed | allowed | allowed | allowed |
| `POST /users` | registers as User, with a password | as nobody (the token gives no extra right) | invites into its synagogue, any role but Root | 403 | invites anywhere, any role |
| `DELETE /session` | 401 | own session | own session | own session | own session |
| `POST /updatePassword` | 401 | own password | own password | own password | own password |
| `POST /users/:id/password_link` | 401 | 403, also for itself | 204 for a member of its synagogue who is not Root, itself included; 403 for a Root | 403 | 204 for anyone |

### 4. Email

`AccountMailer`, text and HTML parts, in English, from the address used today:

- `welcome(user)`: subject "Welcome to Minyanim". No password in it.
- `invitation(user, token)`: subject "You were added to <synagogue name> on Minyanim", with the link and "This link works once and for 7 days."
- `password_link(user, token)`: subject "Choose a new password for Minyanim", with the link and "This link works once and for 2 hours. If you did not ask for it, ignore this email."

The link is `<web url>/#/setPassword?token=<token>`. The web url is `ENV["WEB_URL"]`, defaulting to `https://<APP_HOST>` in production, `http://localhost:3000` in development, and `http://example.com` in test. `ExampleMailer`, `PasswordMailer`, and their views are deleted.

### 5. Web app

- `core/models.ts`: `Tokens { auth_token; refresh_token; expires_in }`; `User.invited`.
- `core/api.ts`: `authenticate` returns `Tokens`; add `refreshSession`, `signOut`, `setPassword(token, password)`, `sendPasswordLink(userId)`; `createUser` is split into `register(user)` returning `Tokens` and `inviteUser(user)`; `registerSynagogue` returns the synagogue and the tokens; `updatePassword(currentPassword, newPassword)`; remove `checkEmail`.
- `core/auth.ts`: both tokens under the key `minyanim-session`; on start, remove `ngStorage-currentUser`. `isLoggedIn` is true while a refresh token is stored. `logout()` calls `signOut`, then clears and goes home whatever the answer.
- `core/auth.interceptor.ts`: send `Authorization: Bearer <token>`. On a 401 from any route except `/authenticate`, `/session/refresh`, and `/setPassword`: refresh once (one refresh shared by the requests waiting on it) and repeat the request. If the refresh is refused, read the stored refresh token again; if another tab replaced it, retry with that one; otherwise clear the session, go home, and show "Please sign in again".
- `core/navigation.guard.ts`: a route marked `data: { deepLink: true }` opens on a first page load. The check on the expired access token goes away (the interceptor handles it).
- New public page `setPassword` (`pages/public/set-password`, `deepLink`): password and repeat. Success: "Your password is set. Sign in." and the sign-in page. Invalid link: "This link is no longer valid. Ask for a new one." with a link to "Forgot password".
- `login`: "password renewal required" shows "Your password must be renewed. We sent a link to your email."; 429 shows "Too many attempts. Wait a few minutes."
- `register-user` and `add-synagogue`: password and repeat fields; on success the member is signed in and lands on the Minyan page; `add-synagogue` no longer checks the email first and shows the taken-email message from the 422.
- `forgot-password`: always "If that email has an account, we sent a link to choose a new password."; the button reads "Send me a link"; 429 as above.
- `profile`: a "Current password" field; a wrong one shows "The current password is wrong."
- `user-edit`: the password form is replaced by one button, "Resend invitation" when the member is invited and "Send password link" otherwise; success shows "Link sent to <email>".
- `user-new`: success reads "Member added. We sent them an invitation."
- `user-list` and `user-view`: an "Invited" badge beside an invited member.
- Every password field: `minlength="8"` and "At least 8 characters."

### 6. Tests

Fixtures: a password of 8 or more characters and `password_set_at` set for the existing users; add `legacy` (initial password, `password_set_at` null) and `invited` (random password, null).

Integration, one test per line of the two tables above, and besides:

- an access token past 15 minutes, one without `session_id`, and one whose session was deleted are each refused;
- refresh returns a new refresh token; the old one is refused within 60 seconds and the session survives; after 60 seconds it ends the session; an expired session and an inactive member are refused;
- sign-out ends that session and leaves the member's other session working;
- deactivating a member and deleting a member end their sessions;
- the initial password: no session, one email whose link sets a password; `invalid credentials` for the initial password on an account that chose another;
- a password link works once; a newer link cancels the older; an invitation is refused after 7 days and a reset after 2 hours (`travel_to`); a member whose invitation expired gets a working link from `POST /forgotPassword`;
- `POST /setPassword` deletes every session; `POST /updatePassword` keeps only the current one;
- `POST /forgotPassword` answers 204 and sends nothing for an unknown email and for an inactive member;
- the eleventh request within 3 minutes is 429 on each limited route;
- each password rule (7 characters, `123456`, the own email);
- no response contains `password_digest`, `password_set_at`, or `password_link_sent_at`.

A model test for the migration's rule (a user with the initial password is left invited; another is not) and mailer tests for the three emails.

Vitest: `Auth` (storage, removal of the old key) and the interceptor (Bearer, one shared refresh, the retry after another tab's refresh, sign-out when refused).

Playwright (`e2e/app.spec.ts`; the seeded Root gets a chosen password in `db/seeds.rb`, 8 or more characters, with `password_set_at` set):

- a member registers with a password and lands signed in on the Minyan page; signs out; signs in with it;
- a synagogue is registered with a password and its Admin lands signed in;
- an Admin adds a member, sees "Invited", and "Resend invitation" confirms;
- "Forgot password" shows the same message for a known and an unknown email;
- `/#/setPassword?token=bad` opens on a first load and shows the invalid-link message;
- changing the password in the profile with a wrong current password fails, and with the right one succeeds;
- the existing tests updated for the new texts.

### 7. Docs

`docs/03-data-model.md` (columns and `sessions`), `docs/04-user-flows.md` (join, register a synagogue, sign in and recover, manage members), `docs/05-screen-map.md` (`setPassword`), `README.md` if it describes passwords, `minyanimbackend/README.md` ("Authentication", and `WEB_URL` under production configuration), `DEVELOPMENT.md` (the seeded account's password; where to read a mailed link in development: the backend's log), `.claude/project.md` ("The running stack": how to sign in and create each role now), `planning/built-milestones.md`, the Risks of `PLAN.md`, and this file deleted.

## Acceptance criteria

1. No code path creates an account with a password its owner did not choose, and `123456` starts no session for any account.
2. An access token stops working 15 minutes after it was issued, and at once after sign-out, a password set by link, deactivation, or deletion.
3. A browser that stays open keeps working past 15 minutes without the member signing in again, and two tabs open at once do not sign each other out.
4. A password link works once; a used, replaced, or expired one is refused with the same message.
5. `POST /forgotPassword` gives the same status and body for a known and an unknown email.
6. Every cell of the permission table has a passing integration test.
7. Every verification command of `.claude/project.md` passes, the end-to-end tests included.

## How to try it

With the stack running and a seeded database:

1. Register a member at http://localhost:3000 choosing a password: the Minyan page opens without signing in.
2. As the seeded Root, add a member. `docker compose logs backend` shows the invitation; open its link, choose a password, sign in.
3. In `bin/rails console`, give a member the old state (`update_columns(password_digest: BCrypt::Password.create("123456"), password_set_at: nil)`), then sign in with `123456`: the renewal message appears and the log shows the email.
4. Sign in on two browsers as the same member; change the password in one: the other is sent to sign in at its next request.

## Risks

- **Existing data at deployment**: every signed-in browser is signed out once (old tokens carry no session). Accounts with the initial password cannot sign in until they open the link mailed at their first attempt, or one sent by their Admin; an account whose email is not its owner's needs the Admin to correct the email first. Installed copies of the hybrid app stop working.
- **Mail must work in production**: before this milestone a failed email was an inconvenience; now it locks a member out. `WEB_URL` (or `APP_HOST`) must be the address members open, or every link is broken. The maintainer checks both at deployment.
- **Rate limit per process**: with several Puma workers the real limit is a multiple of 10. Acceptable at today's size.
- **Size**: likely above one pull request. If so, slice 1 is sessions (migration 2, access and refresh tokens, sign-out, the web app's `Auth` and interceptor, passwords untouched) and slice 2 is passwords (everything else). Each slice leaves the product working; the `Status:` line says "In progress" and names the slice that remains.

## Out of scope

- Verifying an email address before the account works, and confirming a change of email (backlog).
- A list of a member's sessions and "sign out everywhere".
- Background delivery of email (Milestone 4), the `/api/v1` paths and the RFC 9457 error format (Milestone 3).
- Two-factor sign-in, and sign-in with Google or Apple.
