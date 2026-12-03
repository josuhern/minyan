# Milestone 10: Recurring services

Status: Pending. Not prepared.

Release: 3.

## Goal

An administrator schedules a normal week once, and the services of the following weeks exist without anyone creating them.

## Decisions the preparation pass must apply

Recorded in `planning/decisions.md` under the dates named.

- Recurring services are part of the plan (2026-12-03).

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- Today every service is one row (`prays`: name, description, special, date). The web app's form creates a regular service once per day from a start date to an end date at one time, by sending one request per day (`pray-new.ts`); a special service is a single one with a description. Nothing remembers that those rows belong together, and no days of the week can be chosen.
- Answers belong to one service on one date, so each occurrence must exist as its own service before members can answer for it.
- It needs a background job that creates the coming occurrences; background jobs arrive in Milestone 4.

## Questions for the maintainer

- What can repeat: days of the week at a fixed time only, or also every day, every two weeks.
- How one day of a series is changed or cancelled (a holiday, a different time) without touching the rest.
- How far ahead services exist, and what a member sees beyond that.
- What happens to the answers already given when a series changes.
