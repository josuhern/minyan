# Milestone 13: SMS from the server

Status: Pending. Not prepared.

Release: 4.

## Goal

A reminder can go out as an SMS sent by the server, so it reaches a member who has neither the app nor email at hand.

## Decisions the preparation pass must apply

Recorded in `planning/decisions.md` under the dates named.

- SMS from the server is one of the four reminder channels (2026-12-03).
- It comes after the subscription, because every message costs money (2026-12-03, order of delivery).

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- Users have a `phone` column, entered with a country selector on the web; nothing checks that the number is real or belongs to the user.
- A provider must be chosen; the preparation pass compares them.

## Questions for the maintainer

- Whether SMS is included in the subscription, limited per month, or charged apart.
- The countries messages are sent to.
- Whether a member must agree to receive SMS, and how they stop it.
- Who may send one, and how often.

## Built with the maintainer

It needs an account with an SMS provider, and every message costs money.
