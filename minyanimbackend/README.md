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

`POST /authenticate` with `email` and `password` returns `{ "auth_token": "<JWT>" }`.
Send the token in the `Authorization` header, either raw or as `Bearer <token>`.
Tokens are signed with the app's `secret_key_base`.

## Production configuration

All secrets come from environment variables:

| Variable | Purpose |
|----------|---------|
| `SECRET_KEY_BASE` | Signs API tokens. Required. Generate with `bin/rails secret`. |
| `DATABASE_URL` *or* `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD` | PostgreSQL connection |
| `SMTP_PASSWORD` | Password for the outgoing mail account. `SMTP_USERNAME`, `SMTP_ADDRESS`, `SMTP_PORT` and `SMTP_DOMAIN` default to the Gmail account the app used before. |
| `APP_HOST` | Host used in email links (default `minyanim.herokuapp.com`) |
| `RAILS_FORCE_SSL` | `true` (default) redirects to HTTPS. Set `false` only for a plain-HTTP deployment. |

Files uploaded through the earlier file endpoints live in `files/` under the app root. The
endpoints are gone, but keep that folder on persistent storage so the files are not lost.
