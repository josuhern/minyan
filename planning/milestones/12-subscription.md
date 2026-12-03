# Milestone 12: Subscription with Stripe

Status: Pending. Not prepared.

Release: 4.

## Goal

A synagogue tries the product, then pays a subscription on the web; one that does not pay stops being able to use it.

## Decisions the preparation pass must apply

Recorded in `planning/decisions.md` under the dates named.

- A subscription per synagogue that covers everything, after a trial period; no free plan; members never pay (2026-12-03).
- Payment on the web with Stripe; none inside the apps (2026-12-03).

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- Nothing about payment exists. The home page says "This is Free!" and links to a donation page.
- The synagogues that use the product today have never paid.
- The store rules on apps whose paid service is bought outside them must be read before the apps show anything about the plan; the preparation pass checks them.

## Questions for the maintainer

- The price, the currency, and whether it is monthly, yearly, or both.
- The length of the trial, and whether it asks for a card at the start.
- What happens to the synagogues that already use the product free.
- What a synagogue that stops paying can still do: nothing, read only, or everything for some days.
- Who may pay and see the invoices: any Admin of the synagogue, or one of them.

## Built with the maintainer

It needs a Stripe account, and it moves money.
