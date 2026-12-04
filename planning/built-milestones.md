# Built milestones

What was built, newest last. A milestone is added when it is done.

| Milestone | Done | What it delivered |
|---|---|---|
| 1 Role permissions | 2026-11-29 | Every route enforces Root, Admin, and User from the sign-in token; public registration always creates a User; a synagogue and its Admin are created in one request (`POST /registerSynagogue`); the password hash is never returned or accepted; deactivated users lose access at once; the file endpoints are gone. Delivered straight to `main` (commit `7f0ffce`), before pull requests per milestone were in use. |
| 2 Accounts and sessions | 2026-12-04 | Every password is chosen by its owner: registration sets one and signs in, an invited member and an account still on `123456` get a mailed password link (once, 7 days or 2 hours, dead when the password or email changes); sessions with a 15-minute access token and a rotating 30-day refresh token that sign-out, a password change, deactivation, or deletion end; the web app renews the session across tabs; sign-in and "forgot password" are rate-limited. |
