#!/usr/bin/env bash
# Tests deploy.sh with a stand-in for `bynk` and `npx`, so nothing reaches Cloudflare.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
cat > "$tmp/bin/bynk" <<'SH'
#!/usr/bin/env bash
if [ "$1" = --version ]; then echo "bynk ${FAKE_VERSION:-9.0.0}"; exit; fi
{ echo "args: $*"; echo "key: ${ACCESS_KEY:-none}"; echo "webhook: ${WEBHOOK_URL:-none}"; echo "account: $CLOUDFLARE_ACCOUNT_ID"; cat bynk.toml; } > "$FAKE_LOG"
case " $* " in *" --dry-run "*) exit ;; esac
echo "id" >> bynk.deploy.lock
[ "${FAKE_EXIT:-0}" = 0 ] || exit "$FAKE_EXIT"
echo "deployed = true" >> bynk.deploy.lock
SH
cat > "$tmp/bin/npx" <<'SH'
#!/usr/bin/env bash
case " $* " in *" secret list "*) echo "${FAKE_SECRETS:-[]}"; exit ;; esac
{ echo "npx: $*"; cat; echo; } >> "$FAKE_LOG"
SH
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH" FAKE_LOG="$tmp/log" CLOUDFLARE_API_TOKEN=a-token
copy="$tmp/my copy"

fail() { echo "FAILED: $*" >&2; [ ! -f "$tmp/out" ] || cat "$tmp/out" >&2; exit 1; }
run() { "$root/deploy.sh" "$@" > "$tmp/out" 2>&1; }
deployed() { run "$copy" --yes "$@"; }
refused() { rm -f "$FAKE_LOG"; if run "$copy"; then fail "$1 was accepted"; fi; [ ! -f "$FAKE_LOG" ] || fail "$1 reached bynk"; }
says() { grep -qF -- "$1" "$tmp/out" || fail "it doesn't say: $1"; }
passed() { grep -qF -- "$1" "$FAKE_LOG" || { cat "$FAKE_LOG" >&2; fail "bynk wasn't given: $1"; }; }
settings() {
  printf '%s\n' "# mine" "" "ALERT_TO = me@shop.test" "ALERT_FROM=faults@shop.test" \
    "SITE_URL = https://faults.shop.test/" "SITE_NAME = Shop & co | staging" \
    "ACCOUNT_ID = 0123456789abcdef0123456789abcdef" \
    "SOURCES = https://git.shop.test/shop/blob/{commit}/ blog=https://git.shop.test/blog/blob/{commit}" > "$copy/settings"
}
change() { settings; awk -v from="$1" -v to="$2" 'index($0, from) == 1 { print to; next } { print }' "$copy/settings" > "$tmp/s"; mv "$tmp/s" "$copy/settings"; }

if run; then fail "no folder was accepted"; fi

CLOUDFLARE_API_TOKEN="" run "$copy" || fail "the first run"
says "Fill it in"
says "Also set CLOUDFLARE_API_TOKEN"
refused "the example settings"
says "is still the example"

change ALERT_TO "ALERT_TO = me@shop.test, you@shop.test"; refused "two addresses"
change ALERT_TO "ALERT_TO ="; refused "no address"
change SITE_URL "SITE_URL = https://shop.test/faults"; refused "a path"
change SITE_NAME 'SITE_NAME = a "quoted" name'; refused "a quotation mark"
change ACCOUNT_ID "ACCOUNT_ID = shop"; refused "an account's name"
change SOURCES "SOURCES = https://git.shop.test/shop"; refused "a source with no {commit}"
change SOURCES "SOURCES = git.shop.test/{commit}"; refused "a source that isn't https"
change "# mine" "ADMIN = Sam"; refused "an administrator with no address"
change "# mine" "SIGN_IN_BY_EMAIL = yes"; refused "the setting ADMIN replaced"; says "write ADMIN ="
settings; echo "ALERT_CC = me@shop.test" >> "$copy/settings"; refused "an unknown setting"; says "line 9"
settings; echo "ALERT_TO = you@shop.test" >> "$copy/settings"; refused "a setting set twice"
settings; CLOUDFLARE_API_TOKEN="" refused "no API token"; says "CLOUDFLARE_API_TOKEN"
settings; FAKE_VERSION=1.1.9 refused "an old Bynk"; says "or later"

settings; rm -f "$FAKE_LOG"
if run "$copy" < /dev/null; then fail "a deploy that can't ask was accepted"; fi
[ ! -f "$FAKE_LOG" ] || fail "a deploy that can't ask reached bynk"
says "add --yes"
if grep -q "access key" "$tmp/out"; then fail "a deploy that can't ask made a key"; fi
run "$copy" --dry-run || fail "a dry run"
[ ! -f "$copy/bynk.deploy.lock" ] || fail "a dry run wrote a lock"
if grep -q "access key" "$tmp/out"; then fail "a dry run made a key"; fi

# A deploy that fails halfway keeps what it recorded.
if FAKE_EXIT=3 run "$copy" --yes; then fail "a failed deploy passed"; fi
[ "$(cat "$copy/bynk.deploy.lock")" = id ] || fail "a failed deploy lost its lock"
failed_key=$(sed -n 's/^key: //p' "$FAKE_LOG")

# The next run carries on from that lock, and still makes a key.
run "$copy" --yes || fail "the first deploy"
grep -qx id "$copy/bynk.deploy.lock" || fail "the deploy after a failed one started again"
passed "args: deploy . --yes"
passed 'ALERT_TO = "me@shop.test"'
passed 'SITE_URL = "https://faults.shop.test"'
passed 'SITE_NAME = "Shop & co | staging"'
passed 'account: 0123456789abcdef0123456789abcdef'
passed 'SOURCES = "https://git.shop.test/shop/blob/{commit}/ blog=https://git.shop.test/blog/blob/{commit}"'
passed "workers_dev = false"
passed 'ADMIN = ""'
key=$(sed -n 's/^key: //p' "$FAKE_LOG")
[ "${#key}" = 64 ] || fail "the access key is ${#key} characters"
[ "$key" != "$failed_key" ] || fail "the access key is the same each time"
says "$key"
passed 'custom_domains = ["faults.shop.test"]'
says "Sign in at https://faults.shop.test"

deployed || fail "an update"
passed "key: none"
[ "$(grep -cx id "$copy/bynk.deploy.lock")" = 3 ] || fail "an update started from another lock"

change "# mine" "ADMIN = sam@shop.test"
deployed || fail "an administrator"
passed 'ADMIN = "sam@shop.test"'
echo "SIGN_IN_BY_EMAIL = yes" >> "$copy/settings"
deployed || fail "an administrator beside the setting before"
says "Take it out of"
change "# mine" "SIGN_IN_BY_EMAIL = no"
deployed || fail "the setting before, which was off"
passed 'ADMIN = ""'
if grep -q "SIGN_IN_BY_EMAIL" "$FAKE_LOG"; then fail "bynk was given the setting before"; fi
settings

deployed --new-key || fail "a new key"
passed "npx: --yes wrangler secret put ACCESS_KEY --name bynk-faults"
says "$(sed -n '/put ACCESS_KEY/{n;p;}' "$FAKE_LOG")"
session=$(sed -n '/put SESSION_KEY/{n;p;}' "$FAKE_LOG")
[[ "$session" =~ ^[A-Za-z0-9_-]{43}$ ]] || fail "the session key is not 32 bytes in base64url"

deployed || fail "an update"
if grep -q "READ_KEY" "$FAKE_LOG"; then fail "an update made a read key"; fi
run "$copy" --dry-run --new-read-key || fail "a dry run with a new read key"
if grep -q "READ_KEY" "$FAKE_LOG"; then fail "a dry run stored a read key"; fi
deployed --new-read-key || fail "a new read key"
passed "npx: --yes wrangler secret put READ_KEY --name bynk-faults"
read_key=$(sed -n '/put READ_KEY/{n;p;}' "$FAKE_LOG")
[ "${#read_key}" = 64 ] || fail "the read key is ${#read_key} characters"
says "$read_key"
if grep -q "ACCESS_KEY" "$FAKE_LOG"; then fail "a new read key replaced the access key"; fi

rm -f "$FAKE_LOG"
if deployed --new-webhook < /dev/null; then fail "a webhook with no address was accepted"; fi
if WEBHOOK_URL="http://hooks.shop.test/a-token" deployed --new-webhook; then fail "a webhook without https was accepted"; fi
if grep -q "a-token" "$tmp/out"; then fail "a refused webhook's address was shown"; fi
if deployed --new-webhook --no-webhook; then fail "a webhook both on and off was accepted"; fi
[ ! -f "$FAKE_LOG" ] || fail "a refused webhook reached bynk"
export WEBHOOK_URL="https://hooks.shop.test/a-token"
run "$copy" --dry-run --new-webhook || fail "a dry run with a new webhook"
if grep -q "WEBHOOK_KEY" "$FAKE_LOG"; then fail "a dry run stored a webhook"; fi
deployed --new-webhook || fail "a new webhook"
passed "webhook: none"
passed "npx: --yes wrangler secret put WEBHOOK_URL --name bynk-faults"
[ "$(sed -n '/put WEBHOOK_URL/{n;p;}' "$FAKE_LOG")" = "$WEBHOOK_URL" ] || fail "the webhook's address was changed"
webhook_key=$(sed -n '/put WEBHOOK_KEY/{n;p;}' "$FAKE_LOG")
[[ "$webhook_key" =~ ^whsec_[A-Za-z0-9+/]{43}=$ ]] || fail "the webhook's key is not 32 bytes in base64"
says "$webhook_key"
if grep -q "a-token" "$tmp/out"; then fail "a webhook's address was shown"; fi
unset WEBHOOK_URL
deployed --no-webhook || fail "turning webhooks off where there are none"
if grep -q "secret delete" "$FAKE_LOG"; then fail "a secret that isn't there was deleted"; fi
FAKE_SECRETS='[{"name": "ACCESS_KEY"}, {"name": "WEBHOOK_URL"}, {"name": "WEBHOOK_KEY"}]' \
  deployed --no-webhook || fail "turning webhooks off"
passed "npx: --yes wrangler secret delete WEBHOOK_URL --name bynk-faults"
passed "npx: --yes wrangler secret delete WEBHOOK_KEY --name bynk-faults"

change SITE_URL "SITE_URL = https://bynk-faults.shop.workers.dev"
deployed || fail "a workers.dev address"
if grep -qE "workers_dev|custom_domains" "$FAKE_LOG"; then fail "a workers.dev copy was given a domain"; fi

[ -z "$(git -C "$root" status --porcelain -- bynk.toml)" ] || fail "the checkout's bynk.toml changed"
echo "deploy.sh: all passed"
