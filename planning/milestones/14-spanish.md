# Milestone 14: Spanish

Status: Pending. Not prepared.

Release: 5.

## Goal

Everything a person reads (the web app, both native apps, emails, and reminders) exists in English and Spanish.

## Decisions the preparation pass must apply

Recorded in `planning/decisions.md` under the dates named.

- Languages: English, Spanish, and Hebrew (2026-12-03).
- The native apps already keep their texts in resource files (2026-12-03, engineering choice).

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- The web app's texts are written in its templates, in English, with no translation mechanism; one message of the route guard is in Spanish.
- Emails are English templates in `minyanimbackend/app/views/`.

## Questions for the maintainer

- How the language is chosen: the device's, a setting of the user, a setting of the synagogue, or a mix.
- The language of a reminder: the sender's or each recipient's.
