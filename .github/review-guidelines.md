# Review guidelines for Bynk Faults

These are the maintainers' notes for reviewing a pull request here. Bynk
Faults collects the faults of a project's Bynk Workers, groups them, shows each
at its `.bynk` line and emails when one is new, returns or happens much more often. It is one Worker
with one context (`faults.monitor`) and a D1 database, which people run in
their own Cloudflare account. So a change is judged as a tool that has to be
trusted when everything else is failing, and as something others will install
and update.

Skip what CI already enforces: `bynk fmt --check`, `bynk check`, `bynk test`
at the pinned `BYNK_VERSION`, `tests/deploy.sh` on Linux and macOS, and
`shellcheck`.

## What matters most

- **No fault lost in silence.** A run that can't be read, stored or emailed is
  logged or shown on the front page, never dropped. An email that is refused is
  tried again. Flag an `Err` that is ignored where someone would then believe
  all is well.
- **A fault's data stays private.** A message or stack can hold users' data.
  Emails, their subjects and this Worker's own logs leave the message out, and
  the text for a coding agent has it only when asked. Everything read from a
  fault is escaped where it is shown.
- **Sign-in.** Every page and action but the sign-in forms needs the `Owner`
  cookie, and looks up who holds it, so that someone who is removed is out at once. Only
  an administrator adds or removes people. Emailed links are off without `ADMIN`, go only
  to an address read from `people`, work once for 15 minutes, and are kept only as a
  digest. Asking for one answers the same whether or not the address is someone's. The access key is compared in constant time, has a minimum length
  and a limit on attempts, and no key set lets no one in. No secret appears in
  code, tests, logs or the committed `bynk.toml`.
- **The read-only API.** Every route needs `READ_KEY`, which never signs in or changes
  anything, and is off without one. It gives a message only when asked. Tools depend on
  `/api/v1`: a field may be added there, never renamed or removed.
- **Webhooks.** They leave the message out, and are off without `WEBHOOK_URL`. That address
  can hold a token, so no page, log line or error shows it. A failed one is tried again and
  shown on the front page, and its `webhook-id` stays the same. A field may be added to the
  body, never renamed or removed.
- **Grouping.** Two faults are one when they share a Worker, context, handler,
  error type, file and function. The line and the message don't count. A
  change to this splits or merges the faults people already have, so it needs
  a reason and says what happens to them.
- **Opening, fixing and ignoring.** An ignored fault never opens or sends an alert. One
  that is fixed in the next version isn't opened by the version it was last
  seen in. Two sightings at once must not lose a count or send two emails or webhooks.
- **Scheduled jobs.** A job is learned from its runs, and one that is silent is one fault,
  not one for each run it misses. A due time worked out wrong is a false alarm for everyone
  with that schedule, so `nextDue` must agree with Cloudflare's parser, `saffron`. A schedule
  that can't be read is never due.
- **Spikes.** An open fault spikes at 20 times in a clock hour and three times its busiest
  hour of the last eight days, and at most once a day. One statement finds and marks it, so
  two checks at once send one alert. A false alarm teaches people to ignore the emails, so a
  change to the rule needs a reason.
- **Busy Workers.** The collector is handed every run of every watched Worker.
  Flag a database write for each run that isn't a fault, other than a scheduled job's, and a query or a
  table that grows without a limit.
- **It must not watch itself into a loop.** A fault in Bynk Faults may not
  cause another.

## The database and setup

- Copies in use are updated with `git pull` and `./deploy.sh`. A migration only
  adds, is a new file, and works on a database with faults in it. A merged
  migration is never edited.
- `deploy.sh` works with macOS's bash 3.2 and awk. It reads `settings` and never
  runs it, keeps the lock even after a failed deploy, and shows a new access
  key where it can't be missed.
- A new setting goes in `settings.example`, `bynk.toml`, `deploy.sh` and the
  README together, with a default that keeps existing copies working.
- `BYNK_VERSION` is moved by hand. The README's "Bynk … or later" moves with it.

## Tests

- A change of behaviour comes with tests in `tests/faults`, with `Clock`,
  `Store`, `Alerts` and `Letters` stubbed or their local stand-ins used, and a change to
  `deploy.sh` with tests in `tests/deploy.sh`.
- Look for missing failure cases: a fault with no stack, line or version, a
  database or an email that fails, a fault that returns, and a request with
  no sign-in.

## Documentation and style

- The README says what counts as a fault, how faults are grouped and what is
  kept. A change to any of these updates it in the same pull request, and a
  change people will notice adds a line to `CHANGELOG.md`.
- British English throughout, in plain sentences, on the pages and in emails
  too. Comments explain why.

## Severity here

- **Blocking:** a way in without the key, a secret or a fault's message
  exposed, faults lost without a sign, a migration that loses data or breaks a
  copy in use, or a test weakened without a reason.
- **Should fix:** a missing test, a failure that isn't shown, an unbounded
  query, or a README out of step with the code.
- **Nit:** wording, naming and small style points. Keep these few.
