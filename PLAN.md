# Plan

The index of the plan. Terms are defined in `GLOSSARY.md`; decisions are in `planning/decisions.md`.

## What we are building

> Defined 2026-11-29, redefined 2026-12-03. This section is the reference for scope decisions: if a task does not serve it, it does not belong in the plan.

**One sentence:** an app that makes sure a synagogue has a minyan at each service: its administrators schedule the services, its members answer from their phone, and reminders reach whoever has not answered.

**Where it is going:** native Android and iOS apps in the stores, in place of the hybrid ones published today, with the web app beside them, all three on one API with one contract.

**Who it is for and how it is paid:** any synagogue. A synagogue registers itself, tries the product for a trial period, and then pays a subscription that covers everything; there is no free plan. The administrator pays on the web, with Stripe. Members never pay.

**Where it stands:** the API (Rails) and the web app (Angular) are in production with real users, free of charge. The native projects are templates with no screens. Reminders work only as SMS from the hybrid app.

**What each release lets people do:**

1. **Release 1, a safe API and a renewed web app.** Everyone has a password they chose and a session that expires; the API answers through one written contract; an administrator reminds members by email from the browser.
2. **Release 2, native apps in the stores.** A member answers for today's services from a native app and receives reminders as push notifications; an administrator schedules services, manages members, and sends reminders from the app, including SMS from their own phone. The hybrid apps are retired.
3. **Release 3, less work for the administrator.** A week of services is scheduled once and repeats; the system reminds members by itself when a service is short of a minyan.
4. **Release 4, a paid product.** A synagogue subscribes and pays on the web; reminders can also go out as SMS sent by the server.
5. **Release 5, languages.** The web app, both native apps, emails, and reminders in English, Spanish, and Hebrew.

**Done means** all of these hold:

1. The native Android and iOS apps are published, do everything the web app does for a member and an administrator, and the hybrid apps are no longer offered.
2. A synagogue nobody has spoken to registers, uses the trial, and pays, without help.
3. One reminder reaches a member through each channel: push, email, SMS from the server, and SMS from the administrator's phone.
4. An administrator schedules a normal week once, and the following weeks appear by themselves.
5. A service short of a minyan triggers a reminder nobody had to send.
6. Every screen, email, and notification exists in English, Spanish, and Hebrew, and the Hebrew ones read right to left.
7. Every route enforces who may call it from the sign-in token, and the API's tests fail when a response stops matching the contract.

**Not part of the product:** purchases inside the apps, a free plan, file uploads, and anything about prayer times or the content of services. The API stays on Rails.

## Where the plan lives

| What | Where |
|---|---|
| Scope and the order of milestones | This file |
| What the product is, release by release | `docs/01-product-brief.md`, `docs/02-scope-by-release.md` |
| What exists today | `docs/03-data-model.md`, `docs/04-user-flows.md`, `docs/05-screen-map.md`, `README.md`, `DEVELOPMENT.md` |
| Vocabulary | `GLOSSARY.md` |
| The spec of each pending milestone | `planning/milestones/<id>-<name>.md`, one file each, deleted when the milestone is done |
| Product decisions by date | `planning/decisions.md` |
| What was built | `planning/built-milestones.md` |
| Ideas outside the plan | `planning/backlog.md` |
| Pull requests and bugs | GitHub: one Milestone per plan milestone, Issues labelled `bug` |

How to read the state of a milestone:

- **Pending**: its file exists in `planning/milestones/`.
- **Prepared**: the `Status:` line of its file says "Prepared <date>". Only prepared milestones are built.
- **In progress**: the `Status:` line says so and names what remains.
- **Done**: its file is gone and it is listed in `planning/built-milestones.md`.

## Milestones, in build order

An unattended run starts on each merge into `main`, builds the first milestone below that is prepared, and stops by itself at one that is not, at one marked "with the maintainer", or at an open `blocker` bug.

### Release 1: a safe API and a renewed web app

| Order | Milestone | Built | Spec |
|---|---|---|---|
| 2 | 3 Contract v1 | unattended | [3](planning/milestones/3-contract-v1.md) |
| 3 | 4 Web cleanup and email reminders | unattended | [4](planning/milestones/4-web-cleanup-and-reminders.md) |

Milestones 1 (role permissions, done 2026-11-29) and 2 (accounts and sessions, done 2026-12-04) are recorded in `planning/built-milestones.md`.

### Release 2: native apps in the stores

| Order | Milestone | Built | Spec |
|---|---|---|---|
| 4 | 5 Native foundations | with the maintainer | [5](planning/milestones/5-native-foundations.md) |
| 5 | 6 Devices and push notifications | with the maintainer | [6](planning/milestones/6-devices-and-push.md) |
| 6 | 7 Android app | with the maintainer | [7](planning/milestones/7-android-app.md) |
| 7 | 8 iOS app | with the maintainer | [8](planning/milestones/8-ios-app.md) |
| 8 | 9 Store release | with the maintainer | [9](planning/milestones/9-store-release.md) |

The native milestones need Android Studio, Xcode, and the store and push accounts, none of which an unattended run has. Their preparation passes say which parts, if any, can be built unattended.

### Release 3: less work for the administrator

| Order | Milestone | Built | Spec |
|---|---|---|---|
| 9 | 10 Recurring services | unattended (API and web) | [10](planning/milestones/10-recurring-services.md) |
| 10 | 11 Automatic reminders | unattended (API and web) | [11](planning/milestones/11-automatic-reminders.md) |

### Release 4: a paid product

| Order | Milestone | Built | Spec |
|---|---|---|---|
| 11 | 12 Subscription with Stripe | with the maintainer | [12](planning/milestones/12-subscription.md) |
| 12 | 13 SMS from the server | with the maintainer | [13](planning/milestones/13-server-sms.md) |

### Release 5: languages

| Order | Milestone | Built | Spec |
|---|---|---|---|
| 13 | 14 Spanish | unattended (API and web) | [14](planning/milestones/14-spanish.md) |
| 14 | 15 Hebrew and right-to-left | unattended (API and web) | [15](planning/milestones/15-hebrew-rtl.md) |

From Release 3 on, a milestone changes the API, the web app, and both native apps. Its preparation pass decides how the native part is delivered.

## Risks

- Deploying Milestone 2 ends every open session once. Accounts that still use the initial password cannot sign in until they open a link sent to their email, so mail delivery and `WEB_URL` (or `APP_HOST`) in production must be right on that day. Its migration checks each existing password with bcrypt outside the lock on `users` (about 0.2 s per account). Installed copies of the hybrid app stop working at that deployment, months before the native apps of Release 2 exist; their users use the web app in the phone's browser meanwhile.
- Milestone 3 replaces every route at once. The web app and the API are deployed together.
- Between Milestone 4 and Milestone 6 the only reminder is email: SMS from the hybrid app is gone and push does not exist yet.
- Charging synagogues that use the product free today may lose them. What happens to them is decided in the preparation pass of Milestone 12.
- SMS from the server costs money per message; a mistake in who may send, or how often, is paid in cash.
- Each store reviews an app before publishing it and may reject it; Release 2 ends when both accept.
- Hebrew reads right to left in every screen of three applications; it is the largest part of Release 5.
- The repository runs no checks on pull requests; the verification of each one is run in the session that builds it.

## Log


One line per run that starts work, so a run that starts in parallel sees the branch and stops.
- 2026-12-04: Milestone 2 (accounts and sessions), run started; built whole, pull request opened.
- 2026-12-04: Fixes of the Milestone 2 minor bugs (#3, #4, #5, #6, #7), run started.
- 2026-12-04: Fixes of the Milestone 2 minor bugs, run resumed on the branch the earlier run left without a pull request.
