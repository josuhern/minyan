# Glossary

The project's vocabulary. Use these terms in specs, user-facing text, commit messages, and pull requests. It holds definitions only, never implementation. The "In the code today" column says what a term is called in code written before this glossary; whether those names change is decided in the preparation pass of the milestone that touches them.

| Term | Meaning | In the code today | Avoid |
|---|---|---|---|
| **Synagogue** | The community a user belongs to. Every user belongs to exactly one, and everything a User or an Admin sees is its own synagogue's. | `synagogues`; `sucursal` in the web app's routes | branch, site, organization |
| **Member** | A person who belongs to a synagogue and has an account, whatever their role. | `users` | contact |
| **User type** (role) | What an account may do: **User**, **Admin**, or **Root**. | `user_types` | |
| **User** (role) | A member who answers for themselves and edits their own profile. | user type `User` | |
| **Admin** | A member who also manages their synagogue: its services, its members, its details. | user type `Admin` | |
| **Root** | The site owner: everything, in every synagogue. | user type `Root` | |
| **Service** | One prayer gathering of a synagogue at a date and time, for example Shacharit on Monday at 7:00. | `prays`; "appointment" in the web app's text | pray, appointment, meeting, event |
| **Special service** | A service outside the routine, with a description (a yahrzeit, for example). | `prays.special` | |
| **Answer** | What a member says about one service: **I will be there**, **Available, if needed**, or **Not available**. A member has at most one answer per service and can change it until the service starts. | `minyanims` (status 1, 2, 3) | attendance (as a record), RSVP |
| **Minyan** | Ten members who answered "I will be there" for the same service. | `MINYAN_SIZE` in the web app | quorum |
| **Reminder** | A message that asks members to answer for a service or to come. | SMS scripts of the hybrid app | notification (as a product term), blast |
| **Reminder message** | The synagogue's default text for a reminder. | `synagogues.message` | |
| **Channel** | A way a reminder travels: push, email, SMS from the server, SMS from the administrator's phone. | | |
| **Active** | A member who can sign in and receives reminders. A deactivated member can do neither. | `users.active` | |
| **Invitation** | The email a member added by an administrator receives, with a link to choose their password. Until they use it they are **invited** and cannot sign in. | `AccountMailer#invitation`; `User#invited?`, `invited` in the API | |
| **Password link** | A single-use link, sent by email, that lets its receiver choose a new password. | `User#password_link_token`, `POST /setPassword`, the `setPassword` page | reset token, magic link |
| **Initial password** | The password every account was created with before members chose their own. It stopped working in Milestone 2. | `User::INITIAL_PASSWORD` | default password |
| **Session** | One sign-in on one device or browser. It lasts while it is used at least once every 30 days, and ends on sign-out, on a password change, or when the member is deactivated. | `sessions`; `Session` | login |
| **Subscription** | What a synagogue pays to use the product. Arrives in Release 4. | | plan (as a tier: there is only one), license |
| **Trial** | The period a new synagogue uses the product before paying. Arrives in Release 4. | | demo |
| **Contract** | The OpenAPI file that says what the API accepts and answers. Arrives in Release 1. | | |
| **Hybrid app** | The mobile app published today, which wraps the web app. It is being replaced. | Cordova scripts in the web app | |
| **Native app** | The Android or iOS app written for that platform. | `minyanimandroid/`, `minyanimios/` | |
