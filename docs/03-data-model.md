# Data model

What exists today, from `minyanimbackend/db/schema.rb`. Update this page in the pull request that changes the schema. Every table has a UUID `id`, `created_at`, and `updated_at`.

## Tables

### `synagogues`

| Column | Notes |
|---|---|
| `name`, `address`, `phone` | Text. Nothing is required by the database. |
| `message` | The synagogue's default reminder message. |

Has many users and services; deleting a synagogue deletes both.

### `user_types`

| Column | Notes |
|---|---|
| `name` | Unique. The code relies on three names: `Root`, `Admin`, `User`. |

### `users`

| Column | Notes |
|---|---|
| `user_type_id`, `synagogue_id` | Both required by the model. A user belongs to exactly one synagogue. |
| `name`, `lastname`, `phone`, `address` | Text. |
| `email` | Unique. The sign-in name. |
| `password_digest` | bcrypt hash. Never returned by the API. |
| `active` | A user who is not active cannot sign in, and a token they already hold stops working. |

Deleting a user deletes their answers.

### `prays` (services)

| Column | Notes |
|---|---|
| `synagogue_id` | Required by the model. |
| `name`, `description` | Text. |
| `special` | Marks a special service. |
| `date` | Date and time of the service, stored in UTC. |

Deleting a service deletes its answers.

### `minyanims` (answers)

| Column | Notes |
|---|---|
| `user_id`, `pray_id` | Both required by the model. |
| `status` | 1 = I will be there, 2 = available, if needed, 3 = not available. |

The API keeps one answer per user and service: a second answer updates the first. No database constraint enforces it.

### `depot_files`

`owner_id`, `path_file`, `file_name`. Kept with the files it points to; no route uses it since Milestone 1.

## Rules the code keeps

- Everything a User or an Admin reads or writes belongs to their own synagogue; Root is not limited.
- A minyan is ten answers with status 1 for one service. Only the web app knows the number.
- A session is a signed token that names the user; nothing about sessions is stored.

## What each release is expected to add

Each milestone's preparation pass defines the tables; this list only says where the model grows.

| Release | Addition |
|---|---|
| 1 | Sessions that can be revoked, and single-use links to set a password. Background jobs. |
| 2 | The devices a member receives push notifications on. |
| 3 | What makes a service repeat, and the record of reminders sent. |
| 4 | The subscription of a synagogue and its state. Consent to receive SMS. |
| 5 | The language of a user or a synagogue. |
