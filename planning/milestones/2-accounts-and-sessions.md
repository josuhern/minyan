# Milestone 2: Accounts and sessions

Status: Pending. Not prepared.

Release: 1.

## Goal

Nobody has a password they did not choose, and a session expires and can be ended.

## Decisions the preparation pass must apply

Recorded 2026-11-29 in `planning/decisions.md`.

- A person who registers chooses their password; the role is always User.
- A user created by an Admin receives an email with a link to set their password.
- "Forgot my password" sends a single-use link.
- Accounts that still have the initial password must change it at their next sign-in.
- Access token of 15 minutes; refresh token of 30 days, rotating, stored in the database; sign-out ends the session; a password change revokes the user's sessions.

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- Today every new account gets the password `123456` (`User::DEFAULT_PASSWORD`) and an email; `POST /forgotPassword` writes a random password and emails it; the token lasts 99 years and cannot be revoked (`JsonWebToken`).
- `GET /checkEmail` and `POST /forgotPassword` reveal whether an address is registered. The preparation pass decides what each answers.
- The web app keeps the token in `localStorage` under the previous app's key and sends it without a `Bearer` prefix (`core/auth.ts`, `core/auth.interceptor.ts`).
- Open questions for the maintainer: the minimum a password must meet; how long a set-password link lasts; what a user with the initial password sees between signing in and changing it; whether an Admin may still set another user's password directly.
