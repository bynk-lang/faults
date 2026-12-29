# Bynk Faults

Collects the faults of your Bynk Workers, groups them, and shows each one at its
`.bynk` line. It emails you when a fault is new, and when one you marked as fixed
returns. Its front page lists the Workers it has heard from, so an empty list of
faults can be trusted.

It is one Worker with a D1 database, and it runs in your own Cloudflare account.
Your Workers don't change: Cloudflare hands their failed runs to this one.

**New.** It first ran on Cloudflare on 26 December 2026, where it caught a test
Worker's fault at the right `.bynk` line and emailed it.

## What you need

- Bynk 1.2.0 or later.
- Workers Paid, in the account that holds the Workers you want to watch.
  Cloudflare delivers failed runs only within one account.
- [Email Sending](https://developers.cloudflare.com/email-service/) on a domain
  in that account, for the emails.

## Set it up

1. Get the code, and name a folder for your copy's settings. Keep that folder in a
   repository of your own, not in this one:

   ```sh
   git clone https://github.com/bynk-lang/faults
   cd faults
   ./deploy.sh ../my-faults
   ```

2. Fill in the `settings` file it made, and run the same command again. It creates the
   database, deploys the Worker, and shows your access key once. Save the key, and
   commit the `bynk.deploy.lock` it wrote beside `settings`.
3. In the Cloudflare dashboard, add the domain in `SITE_URL` to the `bynk-faults` Worker
   (Settings, Domains & Routes). Bynk 1.2.0 can't do that for you
   ([bynk#5678](https://github.com/bynk-lang/bynk/issues/5678)). To do without a domain
   of your own, make `SITE_URL` the Worker's `workers.dev` address.
4. In each project you want to watch, add this to `bynk.toml` and deploy it:

   ```toml
   [deploy]
   tail_consumers = ["foreign(\"bynk-faults\")"]
   ```

5. Check it. Sign in and press **Send a test fault**: it is stored, shown and
   emailed. Then send your Worker a request. The Worker is listed under **Watched
   Workers** within a minute.

## Look after it

- **Update it** with `git pull` and `./deploy.sh ../my-faults`.
  [CHANGELOG.md](CHANGELOG.md) says what is new.
- **See what a deploy would do** by adding `--dry-run`.
- **Replace the access key** by adding `--new-key`. Everyone needs the new one to sign in.
- **Deploy from CI** only after a first deploy by hand, with its `bynk.deploy.lock`
  committed: a build can't keep the ids of what it creates. Add `--yes --locked`.

## What counts as a fault

- An exception that a handler, a job or a queue message ended in.
- A request that was answered with a `500`, thrown or not. Its message is the last
  error the run logged. A `503` or any other answer isn't a fault.
- A scheduled job that answered `Err`.
- A queue message or an event that was refused, could not be read, or was
  dead-lettered.
- A run that Cloudflare stopped for its CPU time or memory.

A fault in an inbound email handler is not seen yet: Bynk only logs it.

## Emails

Faults that turn up together are sent in one email, and no two emails are less than
five minutes apart, so a bad deploy doesn't fill your inbox. An email that Cloudflare
refuses is tried again every five minutes until it goes, and the front page says why.

For the case where Bynk Faults can't run at all, watch it from outside with
[Workers Issues](https://developers.cloudflare.com/workers/observability/issues/).

## Working through faults

- **Fixed in the next version** closes a fault whose fix isn't deployed yet. The
  version it was last seen in can go on failing without opening it again.
- **Fixed already** closes it now. Any later sighting opens it again.
- **Ignore** keeps counting a fault, and never opens or emails it.

Each can be undone. A fault's page lists its latest 20 sightings with their versions
and trace ids, and has a text to copy to a coding agent, with or without the message.

## How faults are grouped

Two faults are the same when they share a Worker, a context, a handler, an error
type, and the `.bynk` file and function they happened in. The line is shown but
doesn't count, because it moves when you edit the code above it.

A scheduled job that answers `Err` is a fault too, listed under its schedule and
service. It has no `.bynk` line, and Bynk leaves out the error's text because it
can hold personal data, so log the reason in the job itself.

A `500` without an exception, and a run stopped for its CPU time or memory, have no
line and no declared route. They are listed under the method and path that were asked
for, with every part that could be a value replaced: `GET /orders/:value`.

## What it keeps

A fault's message and stack can hold your users' data, if your code puts it in an
error. Both are stored in your database and shown to whoever holds the access key.
Emails leave them out. A fault not seen for 90 days is deleted, and so is a Worker
not heard from.

The database is kept in the EU. To keep it elsewhere, change `@jurisdiction` in
`src/faults/monitor/store.bynk` before the first deploy: it can't be changed after.

## Work on it

```sh
bynk test .
bynk fmt --check .
tests/deploy.sh
```

A local run shows lines of generated JavaScript. Cloudflare maps them to `.bynk`
lines for deployed Workers.

## Licence

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you prefer.

The fonts in `assets/fonts`, Instrument Sans and JetBrains Mono, are under the SIL
Open Font License, beside them.
