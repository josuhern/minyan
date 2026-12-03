# Milestone 6: Devices and push notifications

Status: Pending. Not prepared.

Release: 2.

## Goal

A reminder reaches a member's phone as a push notification, as well as by email.

## Decisions the preparation pass must apply

Recorded in `planning/decisions.md` under the dates named.

- Push is one of the four reminder channels (2026-12-03).
- The reminder of Milestone 4 gains push; it is not a second mechanism (2026-12-03).

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- Nothing exists: no device table, no Firebase or Apple push configuration.
- It touches the API (registering and forgetting a device, sending), and both apps (asking for permission, receiving, opening the right service).

## Questions for the maintainer

- What a member can turn off: every reminder, or one channel at a time.
- What the notification says and where tapping it leads.
- Whether a member with the app installed still receives the email.

## Built with the maintainer

It needs a Firebase project and an Apple Developer account with push enabled, which only the maintainer can create.
