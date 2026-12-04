# Minyanim API

JSON API for Minyanim (Rails 8.1, Ruby 4.0, PostgreSQL). It serves the web frontend
in `../minyanimfrontend` and the mobile builds made from it.

For local development, use the Docker setup at the repository root (see `../DEVELOPMENT.md`).

## Commands

Run inside the `backend` container (`docker compose exec backend <command>`) or any
environment with Ruby 4.0 and PostgreSQL:

```sh
bin/rails test        # test suite
bin/rubocop           # style
bin/brakeman          # security static analysis
bin/bundler-audit     # known-vulnerable gems
bin/rails db:prepare  # create + load schema + seed (first run) or migrate
```

## Authentication

`POST /authenticate` with `email` and `password` starts a session and returns
`{ "auth_token": "<JWT>", "refresh_token": "<random>", "expires_in": 900 }`. So do
`POST /users` without a managing token (registration) and `POST /registerSynagogue`
(which also returns the `synagogue`).

- Send the access token in the `Authorization` header as `Bearer <token>` (raw is also
  accepted). It lasts 15 minutes, names the session, and works only while that session
  exists and its member is active. Access tokens are signed with the app's `secret_key_base`;
  a token issued before Milestone 2 (without a session) is refused.
- `POST /session/refresh` with `refresh_token` returns new tokens; the refresh token sent
  stops working (presented again within 60 seconds of its replacement it is refused; later it
  ends the session, however many refreshes ago it was replaced).
  A session lasts 30 days from its last refresh. `DELETE /session` signs out that session.
- Passwords have at least 8 characters of any kind and are never `123456` or the own email. The initial
  password (`123456`) starts no session: sign-in answers 401 `password renewal required`
  and mails a password link.
- Password links (`POST /forgotPassword`, `POST /users/:id/password_link`, the invitation of a
  member added by an Admin) open `<WEB_URL>/#/setPassword?token=...`; `POST /setPassword`
  with `token` and `password` uses one. `POST /users/:id/password_link` answers 422 for a
  member who is not active or has no valid email. `POST /updatePassword` takes
  `current_password` and `new_password`.
- `POST /authenticate` and `POST /forgotPassword` allow 10 requests per 3 minutes per
  address, counted in each server process's memory.

## Production configuration

All secrets come from environment variables:

| Variable | Purpose |
|----------|---------|
| `SECRET_KEY_BASE` | Signs API tokens. Required. Generate with `bin/rails secret`. |
| `DATABASE_URL` *or* `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD` | PostgreSQL connection |
| `SMTP_PASSWORD` | Password for the outgoing mail account. `SMTP_USERNAME`, `SMTP_ADDRESS`, `SMTP_PORT` and `SMTP_DOMAIN` default to the Gmail account the app used before. |
| `APP_HOST` | Host used in email links (default `minyanim.herokuapp.com`) |
| `WEB_URL` | Address of the web app in email links, such as invitations and password links (default `https://<APP_HOST>`). If it is wrong, members cannot choose a password. |
| `RAILS_FORCE_SSL` | `true` (default) redirects to HTTPS. Set `false` only for a plain-HTTP deployment. |

Files uploaded through the earlier file endpoints live in `files/` under the app root. The
endpoints are gone, but keep that folder on persistent storage so the files are not lost.
