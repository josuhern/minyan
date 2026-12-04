# Data model

What exists today, from `minyanimbackend/db/schema.rb`. Update this page in the pull request that changes the schema. Every table has a UUID `id`, `created_at`, and `updated_at`.

## Tables

### `synagogues`

| Column | Notes |
|---|---|
| `name`, `address`, `phone` | Text. Nothing is required by the database. |
| `message` | The synagogue's default reminder message. |

Has many users and services; deleting a synagogue deletes both. The deletion locks the synagogue, then its users, then its services, then every answer of those users or to those services, before it deletes any of them.

### `user_types`

| Column | Notes |
|---|---|
| `name` | Unique. The code relies on three names: `Root`, `Admin`, `User`. A new or changed name has at most 255 characters; a user type keeps a longer one while it does not change. |

Deleting a user type deletes its users. The deletion locks the user type, then its users, then all their answers, before it deletes any of them.

### `users`

| Column | Notes |
|---|---|
| `user_type_id`, `synagogue_id` | Both required by the model. A user belongs to exactly one synagogue. |
| `name`, `lastname`, `phone`, `address` | Text. |
| `email` | Unique. The sign-in name. |
| `password_digest` | bcrypt hash. Never returned by the API. |
| `password_set_at` | When the member last chose a password. Null for a member who never did: one added by an Admin or Root who has not used the invitation, or an account that still has the initial password. The API exposes it only as `invited` (true while null). |
| `password_link_sent_at` | When the last password link was sent. Sending a new one cancels the older links. Never returned by the API. |
| `active` | A user who is not active cannot sign in, and deactivating one ends their sessions at once. |

Deleting a user deletes their answers and their sessions. It locks the user's row first, as a deactivation or a password change does before it ends the user's sessions, so one sent at the same moment waits for the other: sent after the deletion, it finds no user (404). The user's answers are locked next, all at once.

### `sessions`

One row per sign-in on one device or browser.

| Column | Notes |
|---|---|
| `user_id` | Required; deleting the user deletes the row (foreign key with `on_delete: cascade`). |
| `token_digest` | Unique. SHA-256 of the current refresh token; the token itself is never stored. |
| `previous_token_digest` | SHA-256 of the refresh token the last rotation replaced. A refresh checks `replaced_refresh_tokens` first, then this column, which is the only record of a rotation the code before `replaced_refresh_tokens` made while a deployment was under way; the next rotation copies it into `replaced_refresh_tokens` before overwriting it. |
| `rotated_at` | When the refresh token was last replaced. |
| `expires_at` | 30 days after the last sign-in or refresh. An expired row is refused, and deleted at the member's next sign-in. |

Deleting a session deletes its replaced refresh tokens.

### `replaced_refresh_tokens`

Every refresh token a session replaced, one row per rotation. A row lives as long as its session, so an active session gains one row each time it is refreshed (about one per 15 minutes of use).

| Column | Notes |
|---|---|
| `session_id` | Required; deleting the session deletes the row (foreign key with `on_delete: cascade`). |
| `token_digest` | Unique. SHA-256 of the replaced refresh token. |
| `replaced_at` | When the rotation replaced it. Presented again within 60 seconds of this time the token is refused and the session survives (two tabs refreshing at once); later, it ends the session (a stolen token), however many rotations ago it was replaced. |

Rows exist from the fix of issue #3 on; for sessions open before it, only the token of their last rotation was copied from `sessions.previous_token_digest`.

### `prays` (services)

| Column | Notes |
|---|---|
| `synagogue_id` | Required by the model, and must exist when the service is written. The table has no foreign keys: a service's save holds a key-share lock on the synagogue it is written into, and on the one a move leaves, and deleting the synagogue first locks its row. The deletion then destroys a service saved into it first and keeps one moved out of it first; otherwise a save into it answers `must exist`, and a move out of it answers 404, the service having been deleted with it. Rows that already lack one are left as they are. |
| `name`, `description` | Text. |
| `special` | Marks a special service. |
| `date` | Date and time of the service, stored in UTC. |

Deleting a service deletes its answers. It locks the service, then all its answers, before it deletes any of them.

### `minyanims` (answers)

| Column | Notes |
|---|---|
| `user_id`, `pray_id` | Both required by the model, and must exist when the answer is written. The table has no foreign keys: an answer's save holds a key-share lock on its user and its service, and deleting either first locks the row it deletes. A deletion then destroys an answer saved first; an answer saved after it answers `must exist`, also a second answer whose first one the deletion destroys (it waits for the first answer's row, then finds none). Rows that already lack one are left as they are. |
| `status` | 1 = I will be there, 2 = available, if needed, 3 = not available. A new answer, and a status that is sent, must be one of these integers (otherwise 422); a row stored with another value is read as it is, and keeps it while no new status is sent. |

Every deletion that deletes answers locks all of them at once, in the order of their ids, before it deletes any: two deletions that share answers (a user type's or a synagogue's and a service's) then take them in one order, and the second waits for the first instead of the database aborting one.

The API keeps one answer per user and service: a second answer updates the first, also when two answers arrive at the same moment (each takes a lock on the user and the service while it looks for the answer and saves). No database constraint enforces it: rows written before may repeat a pair.

### `depot_files`

`owner_id`, `path_file`, `file_name`. Kept with the files it points to; no route uses it since Milestone 1.

## Rules the code keeps

- Everything a User or an Admin reads or writes belongs to their own synagogue; Root is not limited.
- A minyan is ten answers with status 1 for one service. Only the web app knows the number.
- A session is a row of `sessions`. An access token is a JWT of 15 minutes that names the user and the session; it works only while that row exists, has not expired, and its member is active. Signing out deletes the row; choosing a password through a link deletes every row of the member; changing the own password deletes all but the current one.
- A password link is a signed token, not a row: it embeds the end of the password hash's salt, `password_link_sent_at`, and a digest of the email, so it stops working once used (the password changes), when a newer link is sent, when the member's email changes, or after 7 days (an invitation, for a member who never chose a password) or 2 hours (any other link).
- A password has at least 8 characters of any kind, spaces included, at most 72 bytes (bcrypt's limit: 72 ASCII characters, fewer with accented or non-Latin ones), and is never `123456` or the member's own email.
- A new or changed email is stored without the spaces around it, has at most 254 characters, must look like an email (no spaces, control characters, or invisible characters of any script), and must not belong to another account in any letter case, also when two requests give it to two accounts at the same moment (each takes a lock on the lower-cased email while it checks and saves; the unique index on `email` compares exact emails only). An account keeps an email of another form, or one that another account has in another case, while its email does not change. Sign-in and "forgot password" find an account whatever the letter case of the email typed, unless it matches two accounts only in another case.
- Every user has a synagogue and a user type that exist, also when Root deletes one of them while a member is registered, invited, or moved into or out of it. The users table has no foreign keys; instead a user's save holds a key-share lock on the synagogue and user type it is written into, and on the ones a move leaves, and their deletion first locks the row it deletes. The deletion then destroys a member saved into it first and keeps one moved out of it first; otherwise a save into it answers `must exist`, and a move out of it answers 404, the member having been destroyed with it. Rows that already lack one are left as they are.

## What each release is expected to add

Each milestone's preparation pass defines the tables; this list only says where the model grows.

| Release | Addition |
|---|---|
| 1 | Sessions that can be revoked, and single-use links to set a password. Background jobs. |
| 2 | The devices a member receives push notifications on. |
| 3 | What makes a service repeat, and the record of reminders sent. |
| 4 | The subscription of a synagogue and its state. Consent to receive SMS. |
| 5 | The language of a user or a synagogue. |
