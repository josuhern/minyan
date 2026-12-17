# Project file

What the working agreement needs to know about this project. The skills in `.claude/skills/` and the agents in `.claude/agents/` name nothing of the project themselves; they read it here. They were copied from the `Budget` repository (its generic version of the `inventory` originals) on 2026-12-03.

## Plan

- Index and build order: `PLAN.md`.
- Spec of each pending milestone: `planning/milestones/<id>-<name>.md`. A milestone is pending while its file exists, prepared when the file's `Status:` line says "Prepared <date>", in progress when that line says so and names what remains, and done when the file is deleted. Only prepared milestones are built.
- Decisions by date: `planning/decisions.md`. A later decision wins over an earlier one and over any spec written before it.
- Record of what was built: `planning/built-milestones.md`.
- Ideas outside the plan: `planning/backlog.md`.
- Vocabulary: `GLOSSARY.md`. What the product is and what each release contains: `docs/01-product-brief.md`, `docs/02-scope-by-release.md`. What exists today: `docs/03-data-model.md`, `docs/04-user-flows.md`, `docs/05-screen-map.md`.
- Model of a prepared spec: `planning/milestones/2-accounts-and-sessions.md` as prepared on 2026-12-03 (in the history of `main` once that milestone is built and its file deleted).
- Never built unattended: a milestone whose row in the build order says "with the maintainer"; any work inside `minyanimandroid/` or `minyanimios/` (it needs Android Studio or Xcode); any milestone that needs a new external account (Firebase, Apple Developer, Google Play, Stripe, an SMS provider); and any milestone that needs a new dependency, a change to the production image (`Dockerfile`), or a migration that alters or drops existing columns, unless its spec records that as approved by the maintainer.

## Rules

Read `CLAUDE.md` before changing anything. It holds the layout, the commands, and the rules that do not change.

## Checks on a spec (preparation pass)

- **Code**: controllers, routes, models, columns, and the web app's pages and `Api` methods that exist today. Every route the spec changes is checked against `minyanimfrontend/src/app/core/api.ts`, the only place the web app calls the API.
- **Conventions** in `CLAUDE.md`: an integration test for every route and every refusal, the web app changed in the same milestone as the route it calls, an end-to-end test for every flow a user can see.
- **Permission rules**: work out, in a table, what each new or changed route allows for nobody, User, Admin of the same synagogue, Admin of another synagogue, and Root. A cell the spec leaves empty is a mistake in the spec.
- **Existing data**: production has real users. State what happens to rows that exist today (accounts, tokens already issued, sessions open in a browser) when the milestone is deployed.
- **Decisions and glossary**: a spec that contradicts a later decision loses, and a spec uses the glossary's terms.
- **Every surface**: from Release 2 on, a capability exists in the API, the web app, and both native apps. State which of the four the milestone changes, and for each one it leaves out, when it follows.

## Design check (preparation pass)

State in the spec which of these the milestone touches and how:

- sign-in, tokens, and sessions (`AuthenticateUser`, `AuthorizeApiRequest`, `JsonWebToken`, the web app's `Auth` and interceptor);
- the permission rules (`User#root?`, `#admin?`, `#member_of?`, `#manages_synagogue?`, `#manages_user?`, and `authorize!` in `ApplicationController`);
- the API contract: a route's path, parameters, response shape, or error shape, and with it `api.ts` and `models.ts`;
- outgoing email;
- a new table, background job, gem, or npm package.

## Building

- Order: migration → model → controller and routes → integration tests → web app (`api.ts`, `models.ts`, pages) → unit and end-to-end tests → docs.
- Permissions come from the token's user, never from an id in the request. Every route that is not public calls `authorize!` or is scoped to `current_user`'s synagogue. Forms send whole objects back, so a field the caller may not change is dropped, not rejected.
- The password hash never appears in a response. Parameters go through `params.expect`.
- Tests are part of the milestone: an integration test in `minyanimbackend/test/integration/` for every new or changed route, covering each refusal (no token, another role, another synagogue); a Vitest test for new logic in `core/` or `shared/`; a Playwright test in `minyanimfrontend/e2e/` for every new flow a user can see.
- Migrations are append-only and keep existing data.
- The pages under `docs/` that describe what exists (`03-data-model`, `04-user-flows`, `05-screen-map`) are updated in the pull request that changes a table, a flow, or a screen, and `GLOSSARY.md` in the one that introduces or changes a term.
- Size of one pull request: about 800 changed lines excluding tests. Above that, deliver a coherent slice.

## Verification

```bash
docker compose up --build -d --wait
docker compose exec -T backend bin/rails test
docker compose exec -T backend bin/rubocop
docker compose exec -T backend bundle exec brakeman -q --no-pager
docker compose exec -T backend bin/bundler-audit
docker compose exec -T frontend npx ng test --watch=false
docker compose exec -T frontend npx prettier --check "src/**/*.{ts,html,scss}" "e2e/**/*.ts"
docker compose exec -T frontend npx ng build
```

Then the end-to-end tests, which need a freshly seeded database (the command is in `DEVELOPMENT.md`, "Tests and checks"): `db:seed:replant` first, the Playwright container after it, and `db:seed:replant` again when it ends. All of them must pass. `bin/brakeman` refuses to run when a newer Brakeman exists; `bundle exec brakeman` is the same scan without that check.

The repository runs no checks on pull requests: the verification of the session is the evidence. Cloud sessions prepare Docker first; see "Cloud sessions" in `CLAUDE.md`.

## The running stack

- Web: http://localhost:3000. API: http://localhost:4000 (the same routes the web app reaches under `/api`).
- Sign in with `POST /authenticate` (`email`, `password`); send the `auth_token` it returns as `Authorization: Bearer <auth_token>`. It lasts 15 minutes; `POST /session/refresh` with the `refresh_token` returns new ones. Sign-in allows 10 attempts per 3 minutes from one address (`docker compose restart backend` resets the count).
- Mail is not sent in development; the backend's log shows each email and its links (`docker compose logs backend | grep setPassword`).
- Scopes: every user belongs to one **synagogue**, and a synagogue is the scope. Roles: `User`, `Admin`, `Root` (`README.md`, "Roles").
  - Root: the seeded account of `minyanimbackend/db/seeds.rb`, password `minyanim-root`.
  - Admin of a new synagogue: `POST /registerSynagogue` with `synagogue` and `user` (including a `password` of 8 or more characters); the answer carries the Admin's tokens.
  - User of a synagogue: `POST /users` with `user` (including `synagogue_id` and `password`) and no token; the answer carries the User's tokens.
  - A member added by an Admin or Root (`POST /users` with their token) is invited: they cannot sign in until they choose a password through the link in the log (`POST /setPassword` with `token` and `password`).
  - Two synagogues with an Admin and a User each are enough to try every refusal. Create them; the seed has one synagogue and one account.
- Totals that must still hold afterwards: one answer per user and service (`minyanims` has at most one row per `user_id` and `pray_id`); no user without a synagogue and a user type; a failed request wrote nothing.
- `db:seed:replant` wipes the local database. Run it only for the end-to-end tests, and only when the local database holds nothing but seed and test data; otherwise ask.

## When the breaker runs

On milestones that touch sign-in, tokens, passwords, registration, roles, or the isolation between synagogues, and on those that change who may write a service or an answer. Not on documentation, read-only pages, generated clients, or research.

## Bugs

GitHub Issues of this repository, labelled `bug` and one of `blocker` or `minor`, assigned to the GitHub Milestone named after the plan milestone. A fix closes its issue with `Fixes #<n>` in the pull request.

**A bug that waits on a product decision** also carries the label `decision`. Its body states the question and the options, each with a recommendation, so the maintainer can answer from the issue. While it carries `decision` it is neither fixed nor counted as a pending bug. The two records are kept in step, in the same change, by whoever records the answer (a preparation pass, or any session the maintainer answers in):

1. the decision goes into `planning/decisions.md`, under today's date, naming the issue (`#<n>`);
2. a comment on the issue states the decision in one paragraph and points to that entry (file and date), and the `decision` label is removed; the issue stays open as `bug` until a fix closes it, or is closed by the pull request that records the decision when no code change follows.

Before fixing a bug, read the decisions that name its number: they are its spec, and they win over the issue's text. A bug whose fix needs a decision that is recorded nowhere is not fixed: it gets `decision` and the question, and the run reports it.

## Branches and pull requests

- Milestone: `claude/milestone-<id>-<short-name>`. Preparation: `claude/prepare-milestone-<id>`. Bug fix: `claude/fix-<issue>-<short-name>`.
- Never commit to `main`, never merge, never force-push, never deploy. Unattended runs never change `Dockerfile`, `compose.yaml`, the `Dockerfile.dev` files, or anything under `.github/workflows`.
- The maintainer merges. Preparation pull requests and anything that touches sign-in, tokens, or permissions are always merged by the maintainer.
- The pull request is assigned to the milestone's GitHub Milestone and follows `.github/pull_request_template.md`.

## Models and effort

The skill chooses model and effort for every agent it starts, and passes both explicitly on each call; an agent's definition does not set them. This replaces the rule of 2026-12-03 (every agent on Opus at high effort): the account's usage limit ends a run that spends too much, and a run that ends early costs the most.

Each unit of work is **sensitive** or **standard**:

- **Sensitive:** touches sign-in, tokens, passwords, registration, roles, or the isolation between synagogues, or changes who may write a service or an answer (the same test as "When the breaker runs"). A bug fix on such a surface is sensitive.
- **Standard:** every other change to code, screens, or documents.

| Role | Sensitive | Standard |
|---|---|---|
| `builder` | opus, high | sonnet, high |
| `reviewer` (first round) | opus, high | sonnet, high |
| `breaker` | opus, high | not run |
| `fixer`, first round | opus, high | sonnet, medium |
| `fixer`, second round | opus, high | opus, high |
| `reviewer`, after a fix | same as the fixer | same as the fixer |
| `breaker`, after a fix | opus, medium | not run |

- **Documentation or research only** (no code): builder and reviewer on sonnet, medium. No breaker.
- **Escalate:** when the first review of a standard unit raises a `blocker` or a security finding, the second-round fixer and its reviewer run on opus, high.
- **haiku is not used** for any of these roles.
- Every pull request records, for each role, the model and effort that did the work.

## Resuming a run

A run that ends early (the account's usage limit, a crash, a stopped session) must not lose the work of its finished stages.

- **Stage markers.** After each stage (the builder, the review, each fix round, the verification), the run commits and pushes with a message starting `stage: <name> done`, and updates the branch's draft pull request. That pull request has a `## Estado` section with the stages done, the next stage, and the findings still open (with their ids, severity, and reproduction, so a resumed run can hand them to the fixer).
- **Resume.** Before choosing new work, a run looks for a `claude/milestone-*` or `claude/fix-*` branch whose draft pull request has an `## Estado` section with a next stage. If the branch's last commit is less than five hours old, another run is alive: stop and name it. Otherwise it resumes at the next stage, without repeating the stages marked done.
- **Fallback.** At each stage marker the run replaces its one-shot scheduled resume for that branch with a new one five hours and fifteen minutes later, whose instruction is to follow the resume rule above. A run that finishes (ready or blocked) deletes it. If the scheduling tool is unavailable, the run says so in its pull request and continues.