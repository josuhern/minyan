# User flows

What a person does today, in the web app. Update this page in the pull request that changes a flow. The screens are listed in `docs/05-screen-map.md`.

## Join a synagogue

1. From the home page, choose to register, then "Find my Synagogue".
2. Pick the synagogue from the public list and fill in name, email, phone, and a password (twice; at least 8 characters).
3. The account is created as a User of that synagogue, active, and the member is signed in on the Minyan page. A welcome email is sent; it carries no password. The email address is not verified.
4. If the email already has an account, the form says so.

## Register a synagogue

1. From the home page, choose to register, then add a synagogue.
2. Fill in the synagogue's details and the administrator's, with a password (twice; at least 8 characters).
3. The synagogue and its Admin account are created together, or neither is, and the Admin is signed in on the Minyan page. A welcome email is sent; it carries no password.
4. If the email already has an account, the form says so.

## Sign in, and recover a password

- Sign in with email and password; the app opens on the Minyan page. The session lasts while the browser uses it at least once every 30 days; it renews itself every 15 minutes without the member noticing, in every open tab.
- An account that still has the initial password (`123456`) cannot sign in with it: the page says "Your password must be renewed. We sent a link to your email." and a password link is mailed.
- After 10 attempts in 3 minutes from one address, sign-in and "Forgot password" answer "Too many attempts. Wait a few minutes."
- "Forgot password": enter the email; the page always answers "If that email has an account, we sent a link to choose a new password." A link is mailed only to an active member.
- A password link opens the "Choose your password" page. After choosing one, every session of the member ends and the sign-in page opens. A link works once; a newer link cancels the older; a used, replaced, or expired link says "This link is no longer valid. Ask for a new one." with a way to "Forgot password".
- A signed-in member changes their own password on the Profile page, giving the current one. Their other sessions end; this one stays.
- "Log Out" ends the session of that browser only. A browser whose session ended elsewhere (password changed, member deactivated or deleted) is sent to the home page with "Please sign in again" at its next request.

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

- List the members of the synagogue; members who never chose a password show as "Invited".
- Add a member: they receive an invitation by email, with a link to choose their password that works once and for 7 days, and cannot sign in until they use it. Nobody sets another member's password.
- On a member's edit page, "Resend invitation" (an invited member) or "Send password link" (any other) mails a new link; the member's password and sessions stay valid until they use it. An Admin cannot send one to a Root.
- View, edit, deactivate, or delete a member. Deactivating or deleting one ends their sessions at once.
- Delete buttons and CSV downloads appear on lists only after the Admin enables them in the Profile page's settings.

## Manage the synagogue (Admin)

Edit the synagogue's name, address, phone, and reminder message.

## Remind members

- From a service on the Minyan page ("Send reminder"), or from "Get in touch": choose members and write a message.
- The message goes out as SMS from the sender's phone. This works only in the hybrid app; in a browser both actions say that SMS is not available.

## Run the site (Root)

List, add, view, edit, and delete synagogues, users of any synagogue, and user types.
