# Scope by release

What a person can do at the end of each release, and what is left out of it. The milestones of each release are in `PLAN.md`.

## Today

- A person finds their synagogue and registers into it, or registers a new synagogue and becomes its Admin. Every new account gets the same initial password by email.
- A member sees today's services of their synagogue, answers for each, and sees who answered what and whether there is a minyan.
- An Admin schedules services (one, or one per day over a range of dates), manages the members of the synagogue, edits its details and reminder message, and exports lists to CSV.
- Root manages every synagogue, user, and user type.
- A reminder is an SMS sent from the sender's phone, and only from the hybrid app.
- Everything is in English and free.

## Release 1: a safe API and a renewed web app

In: passwords people choose, set-password and recovery links, sessions that expire and can be ended; one written contract and routes under `/api/v1`; a web app with no trace of the hybrid build; reminders by email, sent by the server.

Out: anything native; push; any new capability.

## Release 2: native apps in the stores

In: Android and iOS apps that do what the web app does for a member and an Admin; reminders as push notifications; SMS from the Admin's own phone; the apps published and the hybrid ones retired.

Out: recurring services, automatic reminders, payment, other languages. Whether Root's screens exist natively is decided in the preparation of Milestones 7 and 8.

## Release 3: less work for the administrator

In: services that repeat; reminders the system sends by itself when a service is short of a minyan.

Out: payment, SMS from the server, other languages.

## Release 4: a paid product

In: trial, subscription, payment on the web with Stripe, and what a synagogue that does not pay can do; reminders as SMS sent by the server.

Out: purchases inside the apps; a free plan.

## Release 5: languages

In: the web app, both native apps, emails, and reminders in English, Spanish, and Hebrew; right-to-left layout for Hebrew.

Out: more languages.

## Never in scope

Prayer times, the content of services, file uploads, and anything of a synagogue beyond gathering a minyan.
