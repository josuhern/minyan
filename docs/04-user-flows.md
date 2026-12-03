# User flows

What a person does today, in the web app. Update this page in the pull request that changes a flow. The screens are listed in `docs/05-screen-map.md`.

## Join a synagogue

1. From the home page, choose to register, then "Find my Synagogue".
2. Pick the synagogue from the public list and fill in name, email, and phone.
3. The account is created as a User of that synagogue, active, with the initial password, which is sent by email.
4. Sign in.

## Register a synagogue

1. From the home page, choose to register, then add a synagogue.
2. Fill in the synagogue's details and the administrator's.
3. The synagogue and its Admin account are created together, or neither is. The Admin gets the initial password by email.
4. Sign in.

## Sign in, and recover a password

- Sign in with email and password; the app opens on the Minyan page.
- "Forgot password": enter the email; a new random password is sent to it.
- A signed-in user changes their own password on the Profile page.

## Answer for a service

1. The Minyan page shows today's services of the member's synagogue, where "today" is the day in the member's time zone.
2. For each service the member chooses "I will be there", "Available, if needed", or "Sorry, Not available". A second choice replaces the first.
3. The page lists who gave each answer, and shows "We have a Minyan!" when ten members answered "I will be there".
4. A service that already started is shown closed and cannot be answered.

## Schedule services (Admin)

1. Open Schedule; services are shown as a list or as a calendar.
2. Add a service: a name and a time, and a start and an end date. One service is created for each day of the range.
3. Or add a special service: a single one, with a description.
4. A service can be viewed, edited, and deleted.

## Manage members (Admin)

- List the members of the synagogue; add one (they get the initial password by email); view, edit, deactivate, or delete one; set a member's password.
- Delete buttons and CSV downloads appear on lists only after the Admin enables them in the Profile page's settings.

## Manage the synagogue (Admin)

Edit the synagogue's name, address, phone, and reminder message.

## Remind members

- From a service on the Minyan page ("Send reminder"), or from "Get in touch": choose members and write a message.
- The message goes out as SMS from the sender's phone. This works only in the hybrid app; in a browser both actions say that SMS is not available.

## Run the site (Root)

List, add, view, edit, and delete synagogues, users of any synagogue, and user types.
