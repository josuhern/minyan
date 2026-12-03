# Plan

The index of the plan. Decisions are in `planning/decisions.md`.

## What we are building

> Defined 2026-11-29. This section is the reference for scope decisions: if a task does not serve it, it does not belong in the plan.

**One sentence:** one API that the web app, the Android app, and the iOS app consume through the same contract, so a synagogue's members can answer for a service from any of them.

**Where it stands:** the API (Rails) and the web app (Angular) are in production with real users. The native Android and iOS projects are templates with no screens. The older hybrid mobile build of the web app is being retired.

**What must hold when the plan is done:**

1. Every route enforces who may call it, from the sign-in token alone.
2. Nobody has a password they did not choose, and a session can be ended and expires by itself.
3. The contract is one OpenAPI file in the repository; the API's tests fail when a response stops matching it.
4. The web app calls the API through a client generated from that file.
5. Kotlin and Swift clients generated from the same file compile inside the Android and iOS projects.
6. An administrator can remind members by email without the hybrid app.

**Not part of this plan:** native screens, push notifications, and file uploads (see `planning/backlog.md`). The API stays on Rails and no framework version changes.

## Where the plan lives

| What | Where |
|---|---|
| Scope and the order of milestones | This file |
| The spec of each pending milestone | `planning/milestones/<id>-<name>.md`, one file each, deleted when the milestone is done |
| Product decisions by date | `planning/decisions.md` |
| What was built | `planning/built-milestones.md` |
| Ideas outside the plan | `planning/backlog.md` |
| Pull requests and bugs | GitHub: one Milestone per plan milestone, Issues labelled `bug` |
| What exists today | `README.md`, `DEVELOPMENT.md` |

How to read the state of a milestone:

- **Pending**: its file exists in `planning/milestones/`.
- **Prepared**: the `Status:` line of its file says "Prepared <date>". Only prepared milestones are built.
- **In progress**: the `Status:` line says so and names what remains.
- **Done**: its file is gone and it is listed in `planning/built-milestones.md`.

## Milestones, in build order

| Order | Milestone | Spec |
|---|---|---|
| 1 | 2 Accounts and sessions | [2](planning/milestones/2-accounts-and-sessions.md) |
| 2 | 3 Contract v1 | [3](planning/milestones/3-contract-v1.md) |
| 3 | 4 Web cleanup and email reminders | [4](planning/milestones/4-web-cleanup-and-reminders.md) |
| 4 | 5 Native clients | [5](planning/milestones/5-native-clients.md) |

An unattended run starts on each merge into `main`, builds the first milestone above that is prepared, and stops by itself at one that is not, or at an open `blocker` bug. Milestone 5 is built in a session with the maintainer; an unattended run that reaches it stops.

Milestone 1 (role permissions, done 2026-11-29) is recorded in `planning/built-milestones.md`. Milestones 1 and 2 come before the contract because the gaps they close are open in production; Milestone 3 is the largest and builds on both.

## Risks

- Milestone 2 ends every open session once: tokens issued before it stop working, and each user signs in again.
- Accounts that still use the initial password are forced to change it; a member who never signed in learns it from an email.
- Milestone 3 replaces every route at once. The web app and the API are deployed as one image, so they change together, but any copy of the hybrid mobile app still installed stops working that day.
- Outgoing email carries registration and password recovery from Milestone 2 on; a mail outage blocks both.

## Log

One line per run that starts work, so a run that starts in parallel sees the branch and stops.
