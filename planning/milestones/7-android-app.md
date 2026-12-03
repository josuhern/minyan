# Milestone 7: Android app

Status: Pending. Not prepared.

Release: 2.

## Goal

The Android app does everything the web app does for a member and for an administrator.

## Decisions the preparation pass must apply

Recorded in `planning/decisions.md` under the dates named.

- The native apps reach the web app's capabilities for members and administrators (2026-12-03, "with what the product does today").
- An administrator can send a reminder as SMS from their own phone: the app opens the phone's messages with the recipients and the text (2026-12-03).

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- `docs/05-screen-map.md` is the list of screens to match; `docs/04-user-flows.md` the flows.
- Root's screens (every synagogue, every user, user types) are the site owner's and may stay on the web; the preparation pass asks.
- It will exceed one pull request; the preparation pass names the slices (member first, then administrator).

## Questions for the maintainer

- Whether Root's screens are built natively or stay on the web.
- Whether the calendar view of services and the CSV export, which exist on the web, are part of the app.

## Built with the maintainer

It needs Android Studio and a device or emulator to verify each screen.
