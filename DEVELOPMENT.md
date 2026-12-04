# Development

Minyanim is a Rails API (`minyanimbackend/`) and an Angular web app
(`minyanimfrontend/`). Everything runs in Docker, so the only requirement is
[Docker Desktop](https://www.docker.com/products/docker-desktop/) (Compose v2).
You don't need Ruby, Node or PostgreSQL installed locally.

| Part     | Stack |
|----------|-------|
| API      | Ruby 4.0, Rails 8.1 (API mode), Puma 8, PostgreSQL 18, JWT auth |
| Web app  | Angular 22 (standalone components, signals, zoneless), TypeScript 6, Bootstrap 5.3, Font Awesome 7 |
| Tooling  | Minitest, RuboCop, Brakeman, bundler-audit · Vitest, Playwright, Prettier |

## Start

From the repo root:

```sh
docker compose up --build
```

The first run builds the images (a few minutes) and creates and seeds the database.
Later runs start in seconds.

Open **http://localhost:3000** and sign in with the seeded account:

| Email                | Password        |
|----------------------|-----------------|
| `yhoshua6@gmail.com` | `minyanim-root` |

A database seeded before Milestone 2 still has `123456` on that account, which no longer
signs in: sign-in answers "password renewal required" and mails a password link. Open the
link from the backend's log (below), or run `bin/rails db:seed:replant` if the database
holds nothing you need.

Development sends no real email. Every email the API sends (welcome, invitation, password
link) is written to the backend's log, with its links:

```sh
docker compose logs backend | grep "setPassword?token="
```

Sign-in and "Forgot password" accept 10 attempts per 3 minutes from one address, counted
in the backend's memory: `docker compose restart backend` resets the count.

To run in the background: `docker compose up --build -d`, then `docker compose logs -f`.

## What runs

| Service    | What                                   | Host port |
|------------|----------------------------------------|-----------|
| `frontend` | Angular dev server (`ng serve`), live reload | `3000` |
| `backend`  | Rails API                              | `4000` (optional, for calling the API directly) |
| `db`       | PostgreSQL 18                          | not exposed; data in the `minyanim_pgdata` volume |

The browser only talks to the frontend. The dev server proxies `/api/*` to
`http://backend:3000` over the Docker network, with the `/api` prefix removed
(`minyanimfrontend/proxy.conf.mjs`). In development the app calls `/api`; production
builds call the API on their own origin (`src/environments/`).

On every start the backend runs `bin/rails db:prepare`. On first boot that creates the
databases, loads the schema and seeds them; afterwards it only applies pending migrations.

## Everyday commands

```sh
docker compose up -d                     # start
docker compose down                      # stop (data is kept)
docker compose down -v                   # stop and delete the database
docker compose logs -f backend

docker compose exec backend bin/rails console
docker compose exec backend bin/rails db:migrate
docker compose exec backend bin/rails db:seed:replant   # wipe data and re-seed
docker compose exec db psql -U postgres minyanim
```

Code in both folders is mounted into the containers. Angular reloads the browser on save,
and Rails reloads app code on each request. Restart the backend after changing config or
initializers: `docker compose restart backend`.

After changing dependencies, rebuild the image:

- `Gemfile`: `docker compose build backend && docker compose up -d backend`
- `package.json`: `docker compose build frontend && docker compose up -d -V frontend`.
  The `-V` flag recreates the volume that holds `node_modules`.

## Tests and checks

```sh
# API: tests, style, security
docker compose exec backend bin/rails test
docker compose exec backend bin/rubocop
docker compose exec backend bin/brakeman
docker compose exec backend bin/bundler-audit

# Web app: unit tests, formatting, production build
docker compose exec frontend npx ng test --watch=false
docker compose exec frontend npx prettier --check "src/**/*.{ts,html,scss}" "e2e/**/*.ts"
docker compose exec frontend npx ng build
```

End-to-end tests (`minyanimfrontend/e2e/`) drive a real browser through the running
stack. They need a freshly seeded database. They run from the official Playwright
image on the Compose network. The suite signs in 7 times, so a second run within 3 minutes
of the first meets the sign-in limit: wait, or `docker compose restart backend` first.

```sh
docker compose exec backend bin/rails db:seed:replant
docker run --rm --network minyanim_default -e BASE_URL=http://frontend:3000 \
  -v "$PWD/minyanimfrontend:/src:ro" -w /e2e mcr.microsoft.com/playwright:v1.65.0-noble \
  bash -c 'cp -r /src/e2e /src/playwright.config.ts . && npm i --no-audit --no-fund @playwright/test@1.65.0 >/dev/null && npx playwright test'
```

## Production

The repo-root `Dockerfile` builds one image: it compiles the Angular app and copies it
into the Rails app's `public/`, so the web app and the API are served from the same
origin, as the original deployment did.

```sh
docker build -t minyanim .
docker run -p 80:80 \
  -e SECRET_KEY_BASE="$(openssl rand -hex 64)" \
  -e DATABASE_URL=postgres://user:password@host:5432/minyanim \
  -e SMTP_PASSWORD=... \
  -v minyanim-files:/rails/files \
  minyanim
```

`minyanimbackend/README.md` lists every environment variable. `SECRET_KEY_BASE` is
required; it signs the access tokens. `WEB_URL` (or `APP_HOST`) must be the address members
open, or every invitation and password link is broken. For a mobile (Cordova) build served from another
origin, set the API's absolute URL in `minyanimfrontend/src/environments/environment.ts`.

## Configuration

Host ports can be changed with environment variables or a repo-root `.env` file:
`FRONTEND_PORT` (default 3000) and `BACKEND_PORT` (default 4000).

## Notes

- `index.html` loads `cordova.js` and `scripts/*.js` for the mobile build. In a browser,
  `cordova.js` returns 404 (the old app did the same) and "Send reminder" / "Get in touch"
  report that SMS sending isn't available.
- The old development database volume (`minyanim_db-data`, PostgreSQL 16) is no longer
  used. Remove it with `docker volume rm minyanim_db-data`.
