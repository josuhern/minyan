# Milestone 11: Automatic reminders

Status: Pending. Not prepared.

Release: 3.

## Goal

When a service is short of a minyan, the members who have not answered are reminded without anyone sending anything.

## Decisions the preparation pass must apply

Recorded in `planning/decisions.md` under the dates named.

- Automatic reminders are part of the plan (2026-12-03).
- They go out through the same reminder as the manual one, by the channels that exist when this is built (2026-12-03).

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- A minyan is ten members who answered "I will be there" (`MINYAN_SIZE` in the web app; the API does not know the number today).
- It needs a background job that looks at upcoming services.

## Questions for the maintainer

- How long before the service the reminder goes out, and whether a second one follows.
- Who receives it: everyone who has not answered, or also those who answered "available, if needed".
- Whether each synagogue can turn it off or change the timing.
- Through which channels it goes, and whether quiet hours apply.
