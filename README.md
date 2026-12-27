# Bynk Faults

Collects the faults of your Bynk Workers, groups them, and shows each one at its
`.bynk` line. It emails you when a fault is new, and when one you marked as fixed
returns.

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

1. In `bynk.toml`, set `ALERT_TO`, `ALERT_FROM` and `SITE_URL` under
   `[env.default.vars]`. Set `SITE_NAME` too if you run more than one copy: every page
   and email shows it. `ACCOUNT_ID` lets a fault link straight to its Worker in
   Cloudflare.
2. Run `bynk deploy .`. It creates the database and makes the `SESSION_KEY` secret.
3. Choose an access key of 24 characters or more, and store it:

   ```sh
   openssl rand -hex 32
   npx wrangler secret put ACCESS_KEY --name bynk-faults
   ```

   Until it is set, no one can sign in.
4. Serve it at the `SITE_URL` you chose: in the Cloudflare dashboard, add that
   domain to the `bynk-faults` Worker. Bynk 1.2.0 doesn't attach a
   `custom_domains` entry for this Worker
   ([bynk#5678](https://github.com/bynk-lang/bynk/issues/5678)).
5. In each project you want to watch, add this to `bynk.toml` and deploy it:

   ```toml
   [deploy]
   tail_consumers = ["foreign(\"bynk-faults\")"]
   ```

## How faults are grouped

Two faults are the same when they share a Worker, a context, a handler, an error
type, and the `.bynk` file and function they happened in. The line is shown but
doesn't count, because it moves when you edit the code above it.

A scheduled job that answers `Err` is a fault too, listed under its schedule and
service. It has no `.bynk` line, and Bynk leaves out the error's text because it
can hold personal data, so log the reason in the job itself.

A run that Cloudflare stopped for its CPU time or memory is a fault too. It
has no line, because Cloudflare sends no stack for it.

## What it keeps

A fault's message and stack can hold your users' data, if your code puts it in an
error. Both are stored in your database and shown to whoever holds the access key.
Emails leave them out. A fault not seen for 90 days is deleted.

The database is kept in the EU. To keep it elsewhere, change `@jurisdiction` in
`src/faults/monitor/store.bynk` before the first deploy: it can't be changed after.

## Work on it

```sh
bynk test .
bynk fmt --check .
```

A local run shows lines of generated JavaScript. Cloudflare maps them to `.bynk`
lines for deployed Workers.

## Licence

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you prefer.

The fonts in `assets/fonts`, Instrument Sans and JetBrains Mono, are under the SIL
Open Font License, beside them.
