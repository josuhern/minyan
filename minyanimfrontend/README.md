# Minyanim web app

Angular 22 app for Minyanim: scheduling prayer services, tracking who will attend,
and administering synagogues, users and user types. It talks to the Rails API in
`../minyanimbackend`.

For local development, use the Docker setup at the repository root (see `../DEVELOPMENT.md`).

## Layout

```
src/app/
  core/      API client, auth/session, alerts, route guard, CSV export, table state
  shared/    form controls (phone, date/time), field errors, table header/pager, SMS bridge
  layout/    dashboard shell (sidebar, menu and permissions per user type)
  pages/     public pages (home, login, registration) and dashboard pages
public/      images, favicon, and the Cordova SMS helper scripts
e2e/         Playwright end-to-end tests
```

URLs use hash routing (`#/login`, `#/dashboard/minyan`) so they work in mobile builds.
The first page load starts at the home page, except on the pages that links from emails open
(`setPassword` and `login`).

## Scripts

```sh
npm start              # dev server (proxy config: proxy.conf.mjs, API_PROXY_TARGET)
npm run build          # production build into dist/minyan/browser
npm test               # unit tests (Vitest)
npm run e2e            # end-to-end tests against BASE_URL (default http://localhost:3000)
```
