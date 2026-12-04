# Minyanim — Claude Code instructions

## What we are building

An app that makes sure a synagogue has a minyan at each service, as native Android and iOS apps and a web app on one API with one contract, paid by subscription. Read "What we are building" at the top of `PLAN.md` before deciding scope. `PLAN.md` is the index of the plan and the order of milestones; the spec of each pending milestone is one file in `planning/milestones/`, and `planning/backlog.md` holds only ideas outside the plan.

A milestone is delivered by the working agreement: `/prepare-milestone` settles the spec with the maintainer, and `/next-milestone` has one agent build it, others review it and try to break it, and a third fix what they find (`.claude/agents/`). What those skills need to know about this project is in `.claude/project.md`.

## Layout

| Folder | What |
|---|---|
| `minyanimbackend/` | The API: Rails 8.1 (API mode), Ruby 4.0, PostgreSQL 18, JWT sign-in, Minitest |
| `minyanimfrontend/` | The web app: Angular 22 (standalone, signals, zoneless), Vitest, Playwright |
| `minyanimandroid/`, `minyanimios/` | Native apps: project templates only, no screens yet |

`README.md` says what the app does and what each role may do. `DEVELOPMENT.md` has every command.

## Where things are written

- `GLOSSARY.md` — the project's vocabulary. Use its terms in specs, user-facing text, commit messages, and pull requests; read it before naming a table, route, or screen, and update it in the pull request that introduces or changes a term.
- `docs/01-product-brief.md`, `docs/02-scope-by-release.md` — what the product is and what each release contains.
- `docs/03-data-model.md`, `docs/04-user-flows.md`, `docs/05-screen-map.md` — what exists today. Update them when a table, a flow, or a screen changes.
- `planning/decisions.md` — product decisions by date. A later decision wins over an earlier one and over any milestone spec written before it.
- `planning/built-milestones.md` — what was built; a milestone is added when it is done.
- `README.md` and `DEVELOPMENT.md` — the summary for a newcomer and every command. Update them when behavior, roles, or commands change.

## How to verify a change

Nothing is installed on the machine; everything runs in the containers. Docker Desktop may be closed: `open -a Docker` and wait for `docker info`.

The commands are under "Verification" in `.claude/project.md`. A change is not verified until all of them pass, the end-to-end tests included. Report failures with their output; never describe a check as passing without having run it.

- Rails reloads app code on each request and Angular on save; rebuild an image only after changing `Gemfile` or `package.json` (`DEVELOPMENT.md`, "Everyday commands").
- The end-to-end tests need `db:seed:replant`, which wipes the local database. Check first that it holds only seed and test data.
- Do not run `docker compose down -v` unless asked.

## Cloud sessions (Claude Code on the web, unattended runs)

Verified for this repository on 2026-12-04 (the runs that built Milestone 2 and fixed its minor bugs). The session proxy is the one in `$HTTPS_PROXY`; its port differs from session to session, so never hard-code it.

- `gh` porcelain (`gh pr`, `gh issue`) does not work: GraphQL is refused. `gh api` (REST) works for pull requests, issues, labels, and milestones. `git push` to a `claude/` branch works.
- The Docker daemon is not running at start. Start it with `nohup dockerd > /tmp/dockerd.log 2>&1 &` and wait for `docker info` to show a server; `docker compose` and image pulls work after that.
- Image builds that download packages fail as written: containers do not trust the session proxy's certificate, cannot reach the proxy unless on the host network, and the proxy refuses `deb.debian.org`, so the backend's `apt-get` step cannot run at all. Never change the real Dockerfiles for this. Build each image by hand from a git-ignored copy of its Dockerfile, on the host network, under the name compose expects; the backend copy starts from the full `ruby` image, which already has the build tools and `libpq`, and drops the `apt-get` step. Then run compose without `--build`:

  ```bash
  for d in minyanimbackend minyanimfrontend; do cp /root/.ccr/ca-bundle.crt $d/ccr-ca.crt; done
  awk '/^RUN apt-get/{skip=1} skip&&/^$/{skip=0;next} !skip{sub(/ruby:\$RUBY_VERSION-slim/,"ruby:$RUBY_VERSION"); print} /^FROM /{print "COPY ccr-ca.crt /etc/ccr-ca.crt"; print "ENV SSL_CERT_FILE=/etc/ccr-ca.crt"}' minyanimbackend/Dockerfile.dev > minyanimbackend/Dockerfile.dev.ccr
  awk '{print} /^FROM /{print "COPY ccr-ca.crt /etc/ccr-ca.crt"; print "ENV SSL_CERT_FILE=/etc/ccr-ca.crt NODE_EXTRA_CA_CERTS=/etc/ccr-ca.crt npm_config_cafile=/etc/ccr-ca.crt"}' minyanimfrontend/Dockerfile.dev > minyanimfrontend/Dockerfile.dev.ccr
  P=$HTTPS_PROXY   # the session proxy; its port changes between sessions
  docker build --network host --build-arg HTTPS_PROXY=$P -f minyanimbackend/Dockerfile.dev.ccr -t minyanim-backend minyanimbackend
  docker build --network host --build-arg HTTPS_PROXY=$P -f minyanimfrontend/Dockerfile.dev.ccr -t minyanim-frontend minyanimfrontend
  docker compose up -d --wait
  ```

- The end-to-end command of `DEVELOPMENT.md` cannot `npm i` inside the Playwright container (it sits on the compose network, away from the proxy). Build an image with the package already installed, once, and run the tests from it:

  ```bash
  mkdir -p /tmp/e2eimg && cp /root/.ccr/ca-bundle.crt /tmp/e2eimg/ca.crt
  printf 'FROM mcr.microsoft.com/playwright:v1.65.0-noble\nCOPY ca.crt /etc/ccr-ca.crt\nWORKDIR /e2e\nRUN NODE_EXTRA_CA_CERTS=/etc/ccr-ca.crt npm_config_cafile=/etc/ccr-ca.crt npm i --no-audit --no-fund @playwright/test@1.65.0\n' > /tmp/e2eimg/Dockerfile
  docker build --network host --build-arg HTTPS_PROXY=$HTTPS_PROXY -t minyanim-e2e /tmp/e2eimg
  docker run --rm --network minyanim_default -e BASE_URL=http://frontend:3000 -v "$PWD/minyanimfrontend:/src:ro" minyanim-e2e bash -c 'cp -r /src/e2e /src/playwright.config.ts . && npx playwright test'
  ```

- `bin/bundler-audit` updates its advisory database with git, which does not read `SSL_CERT_FILE`: run it as `docker compose exec -T -e GIT_SSL_CAINFO=/etc/ccr-ca.crt backend bin/bundler-audit`.
- A change to `Gemfile.lock` is made in a throwaway container on the host network (`docker run --rm --network host --entrypoint "" -e HTTPS_PROXY=$HTTPS_PROXY -v "$PWD/minyanimbackend:/app" -w /app minyanim-backend bundle lock ...`), then the backend image is rebuilt as above and the container recreated (`docker compose up -d --wait --force-recreate backend`).
- The environment's own notes are in `/root/.ccr/README.md`; read them if this does not work, and correct this section in the same pull request.
- Say in the pull request how the images were built and name every check that could not run in the session. A check that did not run is never described as passing.

## Rules learned the hard way

- **The web app calls the API only through `minyanimfrontend/src/app/core/api.ts`.** A route that changes is changed there and in `models.ts` in the same pull request, with the pages that use it.
- **Forms send the whole object back.** A user or synagogue form submits every field it loaded, so the API drops fields the caller may not change instead of answering 403; a 403 is for an action the caller may not take at all.
- **`wrap_parameters` is on.** JSON bodies reach `params.expect(user: [...])` whether or not the client nested them, and only model attributes are wrapped.
- **`bin/brakeman` exits without scanning when a newer Brakeman exists.** Use `bundle exec brakeman -q --no-pager`.
- **Production has real users and data.** Migrations keep existing rows; a milestone says what happens to accounts and tokens that exist when it is deployed.

## Workflow

- Never commit to `main`. Work on a branch, open a pull request, and leave the merge to the maintainer. One milestone (or one coherent slice of it) per pull request.
- A finding that is not fixed in its pull request is registered as a GitHub Issue labelled `bug` and `blocker` or `minor`. Open blockers are fixed before a new milestone is built.
- A milestone is built only after its preparation pass. If the next milestone is not prepared, stop and report.
- Product decisions (scope, user-visible behavior the plan does not specify) belong to the maintainer: stop and ask instead of guessing. The conversation with the maintainer is in Spanish; code, commits, plans, and docs are in English.
