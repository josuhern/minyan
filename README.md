# Minyanim

Minyanim helps a synagogue make sure it has a minyan (the ten people needed for
communal prayer) at each service. Administrators schedule the services, members say
whether they are coming, and everyone can see at a glance whether the ten are there.

## What it does

**For members**

- Find their synagogue in the public list and register into it, choosing their password.
- See today's services for their synagogue, in their own time zone.
- Answer each service with one of three options: *I will be there*, *Available, if
  needed* or *Sorry, not available*. Answers can be changed until the service starts.
- See who answered what, and a "We have a Minyan!" banner once ten people have confirmed.
- Edit their own profile, and change their password (giving the current one) or get a
  link to choose a new one by email.

**For synagogue administrators**

- Register a new synagogue; the person who registers it becomes its administrator.
  Whoever registers chooses a password and is signed in at once.
- Schedule services, as a list or on a calendar. A service can be marked as special
  and carry a description (a yahrzeit, for example).
- Manage the synagogue's members: add (the member gets an invitation by email to choose
  a password), edit, send a password link, deactivate, delete, and export to CSV. Nobody
  sets another member's password.
- Edit the synagogue's details and its default reminder message.
- Send a reminder to selected members (see [Reminders](#reminders)).

**For the site owner**

- Manage every synagogue, every user and the user types.

## Roles

Each user belongs to one synagogue and has one of three user types. The API enforces
these rules from the sign-in token, whatever the client sends.

| User type | Can do |
|-----------|--------|
| **User**  | See the services of their synagogue, answer for themselves, edit their own profile. |
| **Admin** | Everything a User can, plus manage the services, members and details of their own synagogue. |
| **Root**  | Everything, in every synagogue. |

## Reminders

Reminders are sent as SMS from the phone of the person sending them, which only works
in the older hybrid mobile build of the web app. In a browser, "Send reminder" and
"Get in touch" report that SMS isn't available.

## Repository

| Folder | What | Status |
|--------|------|--------|
| [`minyanimbackend/`](minyanimbackend/README.md) | JSON API: Rails 8.1, Ruby 4.0, PostgreSQL 18, JWT sign-in | In use |
| [`minyanimfrontend/`](minyanimfrontend/README.md) | Web app: Angular 22, Bootstrap 5.3 | In use |
| `minyanimandroid/` | Native Android app: Kotlin, Jetpack Compose | Project template only |
| `minyanimios/` | Native iOS app: SwiftUI | Project template only |

The goal is one API that the web app and both native apps consume through the same
contract.

## Running it

Everything runs in Docker:

```sh
docker compose up --build
```

Then open http://localhost:3000. [DEVELOPMENT.md](DEVELOPMENT.md) covers the seeded
sign-in account, everyday commands, tests and the production image.
