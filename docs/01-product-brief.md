# Product brief

Defined 2026-12-03. Terms are in `GLOSSARY.md`; the decisions behind this page are in `planning/decisions.md`.

## The problem

Communal prayer needs a minyan: ten people present. A small synagogue does not know, until people arrive, whether a given service will have one. Whoever organizes it ends up phoning and texting members one by one, every day.

## What the product does about it

- An Admin schedules the services of the synagogue.
- Each member answers for each service from their phone: I will be there; available, if needed; not available.
- Everyone sees who answered what and whether the ten are there.
- Members who have not answered are reminded: by the Admin with one action, or by the system by itself.

## Who uses it

| Who | What they need |
|---|---|
| A member | To see today's services, answer in one tap, and know whether they are needed. |
| An Admin | To schedule services with little effort, know in advance whether each one has a minyan, and reach the members who have not answered. |
| The site owner (Root) | To see and manage every synagogue, and to be paid. |

## Where people use it

Members and Admins use it on their phones, in native Android and iOS apps. The web app does the same in a browser, and is where a synagogue registers and pays. The site owner works on the web.

## Business model

Any synagogue can register itself. It uses the product for a trial period and then pays a subscription that covers everything; there is no free plan. An Admin pays on the web, with Stripe. Members never pay. The price, the length of the trial, and what happens to the synagogues that use the product free today are decided in the preparation pass of Milestone 12.

## What it is not

It does not calculate prayer times, hold the content of services, or handle anything of a synagogue beyond gathering a minyan: no memberships, donations, seats, or events.
