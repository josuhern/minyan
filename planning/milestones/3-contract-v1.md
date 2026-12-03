# Milestone 3: Contract v1

Status: Pending. Not prepared.

Release: 1.

## Goal

The contract is one OpenAPI file, the API answers under `/api/v1` in one consistent shape, and the web app calls it through a generated client.

## Decisions the preparation pass must apply

Recorded 2026-11-29 in `planning/decisions.md`.

- Routes under `/api/v1`, REST and nested; the old routes are removed in the same deployment.
- JSON in `snake_case`; errors in RFC 9457 with validation errors per field; `page` and `per_page` on users and services only; dates in ISO 8601 UTC with a `timezone` parameter.
- The OpenAPI file is written by hand, the API's tests check responses against it, and the web app's client is generated from it.

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- Today's routes mix REST and camelCase actions (`/getAttendance`, `/praysBySynagogue`, `/todayPrays` with the parameter misspelled `timezome`) and answer errors in three shapes.
- Responses are whole records with joined columns added by `select` (`user_type_name`, `synagogue_name`); there are no serializers.
- The web app reaches the API under `/api` through a dev proxy that strips the prefix, and on its own origin in production (`proxy.conf.mjs`, `src/environments/`).
- This is the largest milestone and will exceed one pull request: the preparation pass names the slices.
- The code calls a service `pray` and an answer `minyanim`; `GLOSSARY.md` calls them service and answer. The preparation pass asks the maintainer whether `/api/v1` uses the glossary's names.
- Copies of the hybrid app still installed stop working when the old routes go. The preparation pass asks the maintainer what those users are told, and when.
- It needs new dependencies (a response validator for the tests, a client generator for the web app); the preparation pass names them and the maintainer approves them.
