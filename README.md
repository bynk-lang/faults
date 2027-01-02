# Bynk Faults

Collects the faults of your Bynk Workers, groups them, and shows each one at its
`.bynk` line. It emails you when a fault is new, and when one you marked as fixed
returns. Its front page lists the Workers it has heard from, so an empty list of
faults can be trusted.

It is one Worker with a D1 database, and it runs in your own Cloudflare account.
Your Workers don't change: Cloudflare hands their failed runs to this one.

**New.** Bynk Faults watches a live service already, but its first release was in
December 2026: [tell us](https://github.com/bynk-lang/faults/issues) what goes wrong or is missing.

## What you need

- Bynk 1.6.0 or later, to deploy it. The Workers it watches can be on an older one, but
  those built with 1.4.0 or later tell it more, and only those deployed with 1.5.1 or
  later link to their source.
- Workers Paid, in the account that holds the Workers you want to watch.
  Cloudflare delivers failed runs only within one account.
- A domain in that account to serve it on, such as `faults.your-domain.com`. To do
  without one, make `SITE_URL` the Worker's `workers.dev` address.
- [Email Sending](https://developers.cloudflare.com/email-service/) on a domain
  in that account, for the emails.
- A [Cloudflare API token](https://developers.cloudflare.com/fundamentals/api/get-started/create-token/)
  for that account, in `CLOUDFLARE_API_TOKEN`. Being signed in with Wrangler isn't
  enough, because the deploy checks the email domain with Cloudflare's API. It needs
  Workers Scripts Edit, D1 Edit and Email Sending Read, and on the domain's zone, Zone
  Read and Workers Routes Edit.

## Set it up

1. Get the code, and name a folder for your copy's settings. Keep that folder in a
   repository of your own, not in this one:

   ```sh
   git clone https://github.com/bynk-lang/faults
   cd faults
   export CLOUDFLARE_API_TOKEN=…   # the token described above
   ./deploy.sh ../my-faults
   ```

2. Fill in the `settings` file it made, and run the same command again. It creates the
   database, deploys the Worker at the domain in `SITE_URL`, and shows your access key.
   Save the key, which is the way in when email fails, and commit the
   `bynk.deploy.lock` it wrote beside `settings`. If
   something else already uses that domain, you are asked before it is replaced, except
   in CI.
3. In each project you want to watch, add this to `bynk.toml` and deploy it:

   ```toml
   [deploy]
   tail_consumers = ["foreign(\"bynk-faults\")"]
   ```

4. Check it. Sign in with a link sent to `ADMIN`, or with the key, and press **Send a test fault**: it is stored, shown and
   emailed. The email can take five minutes, or up to twenty just after a first deploy,
   while Cloudflare starts the schedule that sends it. Then send your Worker a request. The Worker is listed under **Watched
   Workers** within a minute.

## Look after it

- **Update it** with `git pull` and `./deploy.sh ../my-faults`.
  [CHANGELOG.md](CHANGELOG.md) says what is new.
- **See what a deploy would do** by adding `--dry-run`.
- **Replace the access key** by adding `--new-key`. It signs everyone out.
- **Deploy from CI** only after a first deploy by hand, with its `bynk.deploy.lock`
  committed: a build can't keep the ids of what it creates. Add `--yes --locked`.
  For [Workers Builds](https://developers.cloudflare.com/workers/ci-cd/builds/configuration/#api-token),
  make the token under **My Profile**, **API Tokens**: it doesn't take one that belongs to
  the account. Elsewhere either kind works.

## People

`ADMIN` in `settings` is the email address of the first administrator. They sign in with a
link sent to that address, and add other people under **People**. Each person signs in the
same way, as themselves. A link works once, within 15 minutes, on any device.

| | Member | Administrator | Access key |
|---|---|---|---|
| See faults, and mark them fixed or ignored | Yes | Yes | Yes |
| Send a test fault | Yes | Yes | Yes |
| Add and remove people | No | Yes | Yes |
| Works when email doesn't | No | No | Yes |

- Someone you add gets an email that says where to sign in. It holds no link that signs
  them in.
- Someone you remove is signed out at once. The person `ADMIN` names can't be removed
  there: change `ADMIN` and deploy, and whoever it named before is out, also if someone had
  added them. Look at **People** after to see who is left.
- Whoever can read a person's inbox can sign in as them, so add people by their own
  addresses, not by shared ones.
- The sign-in page doesn't say whether an address belongs to someone. If a link doesn't
  come, an administrator sees on the front page whether the email was refused. At most one
  goes to a person each minute and five each hour, which a stranger who knows an address
  could use up. The access key still works then.

With `ADMIN` empty, only the access key signs in. Up to 0.3.0 there was `SIGN_IN_BY_EMAIL`
instead: `deploy.sh` says what to write in its place, and changes nothing until you have.

## What counts as a fault

- An exception that a handler, a job or a queue message ended in.
- A request that was answered with a `500`, thrown or not. Its message is the last
  error the run logged. A `503` or any other answer isn't a fault.
- A scheduled job that answered `Err`.
- A scheduled job that didn't run. See "Scheduled jobs".
- A queue message or an event that was refused, could not be read, or was
  dead-lettered.
- A run that Cloudflare stopped for its CPU time or memory.
- A fault in an inbound email handler, from a Worker built with Bynk 1.4.0 or later.
  Before that, Bynk only logged it.

## Scheduled jobs

Bynk Faults learns a scheduled job from its first run, and lists it on the front page with
when it is next due. There is nothing to set up, and the Worker needn't be a Bynk one.

A job that hasn't reported 20 minutes after it was due is a fault, "Job didn't run". You get
one alert, however long it stays silent. When it runs again, its fault is marked as fixed.

- A job that has never run isn't noticed, because there is nothing to learn it from.
- If you remove a job or change its schedule, the old one is a fault once. Mark it as fixed,
  and it leaves the list.
- A job that runs every few minutes can skip a run or two without a fault.

## Emails

Faults that turn up together are sent in one email, and no two emails are less than
five minutes apart, so a bad deploy doesn't fill your inbox. An email that Cloudflare
refuses is tried again every five minutes until it goes, and the front page says why.

An open fault that suddenly happens much more often sends an email too: when it has
happened at least 20 times in a clock hour, and at least three times as often as in its
busiest hour of the last eight days. So a fault that is always busy in office hours, or in a
nightly job, sends none. Each fault sends at most one of these a day. A new or returned
fault is left alone until it has one full hour to compare with. After an update from 0.5.0
or earlier, the faults you already have are left alone for eight days, while their hours are
counted.

For the case where Bynk Faults can't run at all, Cloudflare watches it from outside:
[Issues](https://developers.cloudflare.com/workers/observability/issues/) is on for its
Worker. Choose who hears of one in Cloudflare's dashboard.

## Webhooks

Bynk Faults can also send each new or returned fault, and each one that happens much more
often, to an address of yours. This asks for the address, which must start with
`https://`, and shows a signing key for the receiver:

```sh
./deploy.sh ../my-faults --new-webhook
```

Both are secrets on the Worker, because an address often holds a token. Run it again to
change them, and `--no-webhook` to stop. **Send a test fault** sends a webhook too. Each is
a `POST` with a body like this:

```json
{
  "type": "fault.new",
  "timestamp": "2027-01-01T10:33:36.000Z",
  "data": {
    "site": "Shop staging",
    "fault": { "id": 12, "url": "https://faults.your-domain.com/faults/12", "kind": "Error" }
  }
}
```

`type` is `fault.new`, `fault.returned` or `fault.spiking`, and `fault` has every field that the
[read-only API](#read-faults-from-a-tool) lists. The fault's message is left out, as it is
from the emails. With `fault.spiking` there is also `spike`, beside `fault`: `times` since
`since`, the start of the hour, and `busiest`, the most in an hour of the eight days before.

It is signed as [Standard Webhooks](https://www.standardwebhooks.com) describes, so a
receiver can check it with one of that standard's libraries and the key. `webhook-id` is
the same each time a webhook is tried again, so a receiver can ignore repeats.

Answer with any `2xx` status within 15 seconds. Anything else, a redirect included, is a
failure: Bynk Faults waits five minutes and tries again, until it succeeds or the fault is
closed, and the front page says why. Slack, Discord and Teams each want a format of their
own, so they need something in between.

## Working through faults

- **Fixed in the next version** closes a fault whose fix isn't deployed yet. The
  version it was last seen in can go on failing without opening it again.
- **Fixed already** closes it now. Any later sighting opens it again.
- **Ignore** keeps counting a fault, and never opens it or sends an alert.

Each can be undone. A fault's page draws how often it happened in each hour of the last
eight days. It lists its latest 20 sightings with their versions
and trace ids, and has a text to copy to a coding agent, with or without the message.

## Links to the source

Set `SOURCES` in `settings` to where your Workers' files are on the web, and each
`.bynk` line of a fault links to that line, at the commit the Worker was built from:

```
SOURCES = https://github.com/you/shop/blob/{commit}
```

GitHub and GitLab addresses both work. It needs Workers deployed
by `bynk deploy` 1.5.1 or later, from a Git checkout: an older one doesn't say which commit
it is. A run that Cloudflare stopped at a limit never does. When a build had changes that weren't committed, the
page says so, because a line can then differ.

## Read faults from a tool

A read-only API gives the same faults as JSON, for an editor, a script or a coding
agent. It is off until you give it a key of its own:

```sh
./deploy.sh ../my-faults --new-read-key
curl -H "Authorization: Bearer $READ_KEY" https://faults.your-domain.com/api/v1/faults
```

| Address | Answers |
| --- | --- |
| `/api/v1/faults` | The open faults, latest first, at most 200 (`more` says if there may be others). `?worker=shop-api` keeps to one Worker, and `?all=true` adds those fixed or ignored. Also the Workers heard from, and any trouble Bynk Faults has had in the last week. |
| `/api/v1/faults/12` | One fault, with every `.bynk` line of its stack and its latest 20 sightings. `?message=true` adds its message, which can hold your users' data. |

The key only reads. It can't sign in or change a fault, and each `--new-read-key` ends the
one before. A copy without a key answers `404`, and a wrong key gets `401`. If Cloudflare
Access is in front of your copy, the tool has to pass that too.

Bynk 1.6.0 or later also has an experimental `bynk faults`, which reads them in the
terminal. Say where your copy is in the project's `bynk.toml`, and put the read key in
`BYNK_FAULTS_KEY`:

```toml
[faults]
url = "https://faults.your-domain.com"
```

`bynk faults` lists the open faults, and `bynk faults 12` shows one. It leaves out the
fault's message unless you add `--message`.

## How faults are grouped

Two faults are the same when they share a Worker, a context, a handler, an error
type, and the `.bynk` file and function they happened in. The line is shown but
doesn't count, because it moves when you edit the code above it.

A scheduled job that answers `Err` is a fault too, listed under its schedule and
service. It has no `.bynk` line, and Bynk leaves out the error's text because it
can hold personal data, so log the reason in the job itself.

A `500` without an exception has no line. It is listed under its declared route,
`shop.api GET /orders/:id`, when the Worker was built with Bynk 1.4.0 or later.

For an older Worker, and for a run stopped for its CPU time or memory, only the method
and path that were asked for are known. Every part that could be a value is replaced:
`GET /orders/:value`.

## What it keeps

A fault's message and stack can hold your users' data, if your code puts it in an error.
Both are stored in your database and shown to everyone who can sign in. The read key
gives the message too, when asked for it. Emails and webhooks leave them out. A fault not seen for 90
days is deleted, and so is a Worker not heard from. How often each fault happened in each
hour is kept for eight days, as counts alone, and goes with its fault. The names and addresses of people are
kept until you remove them. A
person's name stays on the faults they marked, for as long as the fault is kept.

The database is kept in the EU. To keep it elsewhere, change `@jurisdiction` in
`src/faults/monitor/store.bynk` before the first deploy: it can't be changed after.

## Work on it

```sh
bynk test .
bynk fmt --check .
tests/deploy.sh
```

`tests/probe` is a Worker that fails on purpose, to try a copy with. Deploy it to the
copy's account with `bynk deploy tests/probe`, open `/overflow/99999999999` and
`/answered/1` on it, then delete it with `npx wrangler delete --name faults-trial-probe`.

A local run shows lines of generated JavaScript. Cloudflare maps them to `.bynk`
lines for deployed Workers.

## Licence

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you prefer.

The fonts in `assets/fonts`, Instrument Sans and JetBrains Mono, are under the SIL
Open Font License, beside them.
