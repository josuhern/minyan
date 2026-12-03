# Milestone 4: Web cleanup and email reminders

Status: Pending. Not prepared.

Release: 1.

## Goal

The web app is a browser application with no trace of the hybrid build, and an Admin can remind members by email.

## Decisions the preparation pass must apply

Recorded 2026-11-29 in `planning/decisions.md`.

- Cordova and the SMS scripts are removed.
- The server sends the reminder by email to the active users of the synagogue, using the synagogue's default message.
- Email is sent in the background, on Solid Queue in the same database.
- Email is one of four reminder channels (2026-12-03); the reminder is built so that push (Milestone 6) and SMS from the server (Milestone 13) are added to it, not beside it.

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- `index.html` loads `cordova.js` and `public/scripts/sms.js` and `iosSMS.js`; "Send reminder" (the Minyan page) and "Get in touch" (`send-sms`) call them and report that SMS is not available in a browser.
- URLs use hash routing so they work in the hybrid build; the preparation pass decides whether that stays.
- Today every email is sent inside the request (`deliver_now`).
- Open questions for the maintainer: who may send a reminder (today a User sees "Get in touch" too); whether the sender picks recipients and edits the text, as the SMS page allows; a limit on how often a reminder can be sent.
