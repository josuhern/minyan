# Built milestones

What was built, newest last. A milestone is added when it is done.

| Milestone | Done | What it delivered |
|---|---|---|
| 1 Role permissions | 2026-11-29 | Every route enforces Root, Admin, and User from the sign-in token; public registration always creates a User; a synagogue and its Admin are created in one request (`POST /registerSynagogue`); the password hash is never returned or accepted; deactivated users lose access at once; the file endpoints are gone. Delivered straight to `main` (commit `7f0ffce`), before pull requests per milestone were in use. |
