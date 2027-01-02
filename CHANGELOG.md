# Changelog

What changed in each release of Bynk Faults, newest first. To update your copy, see
"Look after it" in the [README](README.md).

## Unreleased

- An open fault that suddenly happens much more often sends an email, and a webhook with the
  type `fault.spiking`: at least 20 times in an hour, and three times its busiest hour of the
  last eight days. The faults you already have are left alone for the first eight days after
  this update, while their hours are counted.
- A fault's page draws how often it happened in each hour of the last eight days.

## 0.5.0 (1 January 2027)

- A scheduled job that doesn't run when it is due is a fault, with one email or webhook for
  each time it goes silent. Jobs are learned from their runs and listed on the front page.
- It needs Bynk 1.6.0 or later to deploy. The Workers it watches don't need updating.

## 0.4.0 (1 January 2027)

- People: name the first administrator in `ADMIN`, in `settings`. They sign in with an
  emailed link and add others, who each sign in as themselves, as members or
  administrators. The access key still works.
- **If you set `SIGN_IN_BY_EMAIL = yes`**, write `ADMIN = <your address>` in its place.
  `deploy.sh` stops and says so until you do, and your copy runs on as it was.
- A fault says who marked it as fixed or ignored, and when.
- Everyone signs in again once after this update.

## 0.3.0 (1 January 2027)

- Webhooks: each new or returned fault can also go to an address of yours, signed as
  Standard Webhooks describes. Turn them on with `./deploy.sh <folder> --new-webhook`.
- Signing in with a link sent to `ALERT_TO`, so that you don't need to keep the access
  key. Turn it on with `SIGN_IN_BY_EMAIL = yes` in `settings`.

## 0.2.0 (1 January 2027)

- A read-only API, `/api/v1/faults`, with a key of its own. Turn it on with
  `./deploy.sh <folder> --new-read-key`. The experimental `bynk faults`, in a Bynk
  release after 1.5.1, reads it.

## 0.1.0 (31 December 2026)

The first release. It needs Bynk 1.5.1 or later.

- Faults of your Bynk Workers, grouped and shown at their `.bynk` line: exceptions,
  answers of `500`, failed jobs, refused or unreadable queue messages, and runs that
  Cloudflare stopped.
- An email when a fault is new and when a fixed one returns, at most one every five
  minutes, tried again when it can't be sent.
- Faults marked as fixed, fixed in the next version, or ignored, each with an undo.
- Links from a fault to its line on GitHub or GitLab, at the commit the Worker was built
  from (`SOURCES`).
- The latest 20 sightings of each fault, with their versions and trace ids.
- A list of the Workers it has heard from, a test fault, and a warning when Bynk Faults
  itself has trouble.
- `deploy.sh`, which keeps a copy's settings outside the checkout and serves it on your
  domain.
