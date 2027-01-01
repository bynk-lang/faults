#!/usr/bin/env bash
# Deploys one copy of Bynk Faults, with settings kept outside this checkout.
#
#   ./deploy.sh <folder> [--new-key] [--new-read-key] [--new-webhook | --no-webhook]
#               [options for `bynk deploy`]
#
# <folder> holds the copy's `settings` and the `bynk.deploy.lock` of what it has on
# Cloudflare. The first run makes the folder and stops for you to fill in `settings`.
# Run it again after `git pull` to update the copy. `--dry-run` shows what a deploy
# would do. `--new-key` replaces the access key. `--new-read-key` turns the read-only API
# on, or replaces its key. `--new-webhook` asks for an address to send new faults to, or
# takes it from WEBHOOK_URL, and makes the key that signs them. `--no-webhook` stops them.
#
# Works with the bash 3.2 and the tools that macOS has.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fail() { echo "deploy.sh: $*" >&2; exit 1; }

case "${1:-}" in
  '' | -*) fail "say where this copy's settings are kept, such as: ./deploy.sh ../my-faults" ;;
esac
folder=$1
shift
new_key=false
new_read_key=false
new_webhook=false
no_webhook=false
dry_run=false
options=()
for option in "$@"; do
  case "$option" in
    --new-key) new_key=true ;;
    --new-read-key) new_read_key=true ;;
    --new-webhook) new_webhook=true ;;
    --no-webhook) no_webhook=true ;;
    --dry-run | --plan) dry_run=true; options+=("$option") ;;
    *) options+=("$option") ;;
  esac
done
if [ "$new_webhook" = true ] && [ "$no_webhook" = true ]; then
  fail "--new-webhook and --no-webhook can't go together"
fi
# Bynk would take a secret that the Worker reads from the environment, asked to or not.
webhook_url=${WEBHOOK_URL:-}
unset WEBHOOK_URL WEBHOOK_KEY READ_KEY

settings="$folder/settings"
if [ ! -f "$settings" ]; then
  mkdir -p "$folder"
  cp "$here/settings.example" "$settings"
  echo "Made $settings. Fill it in, then run this again."
  [ -n "${CLOUDFLARE_API_TOKEN:-}" ] || echo "Also set CLOUDFLARE_API_TOKEN: README.md lists what the token needs."
  exit 0
fi
folder="$(cd "$folder" && pwd)"
settings="$folder/settings"
lock="$folder/bynk.deploy.lock"

# The file is read, never run. Only these names are settings.
names="ADMIN ALERT_TO ALERT_FROM SITE_URL SITE_NAME ACCOUNT_ID SOURCES"
# 0.3.0 had SIGN_IN_BY_EMAIL, which ADMIN took the place of.
unknown=$(awk -v names=" $names SIGN_IN_BY_EMAIL " '
  /^[ \t]*(#|\r?$)/ { next }
  { name = $0; sub(/[ \t]*=.*/, "", name); sub(/^[ \t]*/, "", name)
    if ($0 !~ /=/ || index(names, " " name " ") == 0) print "line " NR
    else if (seen[name]++) print "line " NR " (" name " is set twice)" }' "$settings")
[ -z "$unknown" ] || fail "$settings: not one of its settings ($names):"$'\n'"$unknown"
setting() {
  awk -v name="$1" '
    { line = $0; sub(/\r$/, "", line); sub(/^[ \t]*/, "", line) }
    index(line, name) == 1 && substr(line, length(name) + 1) ~ /^[ \t]*=/ {
      sub(/^[^=]*=[ \t]*/, "", line); sub(/[ \t]*$/, "", line); print line; exit }' "$settings"
}
alert_to=$(setting ALERT_TO)
alert_from=$(setting ALERT_FROM)
site_url=$(setting SITE_URL)
site_url=${site_url%/}
site_name=$(setting SITE_NAME)
account_id=$(setting ACCOUNT_ID)
sources=$(setting SOURCES)
admin=$(setting ADMIN)

wrong=""
problem() { wrong="$wrong"$'\n'"  $1"; }
address='^[^[:space:]"\\@]+@[A-Za-z0-9.-]+\.[A-Za-z]+$'
[[ "$alert_to" =~ $address ]] || problem "ALERT_TO must be one email address"
[[ "$alert_from" =~ $address ]] || problem "ALERT_FROM must be one email address"
[[ "$site_url" =~ ^https://[A-Za-z0-9.-]+$ ]] || problem "SITE_URL must be https:// and a domain, with no path"
case "$site_name" in *[\"\\]*) problem "SITE_NAME can't have a quotation mark or a backslash" ;; esac
[[ "$account_id" =~ ^[0-9a-f]{32}$ ]] || problem "ACCOUNT_ID must be the account's id, 32 letters and digits (npx wrangler whoami lists yours)"
[ -z "$admin" ] || [[ "$admin" =~ $address ]] || problem "ADMIN must be one email address, or empty"
case "$(setting SIGN_IN_BY_EMAIL)" in
  '' | no) ;;
  *)
    if [ -z "$admin" ]; then
      problem "SIGN_IN_BY_EMAIL has been replaced: write ADMIN = <the address of who runs this copy> in its place"
    else
      echo "SIGN_IN_BY_EMAIL does nothing now that there is ADMIN. Take it out of $settings."
    fi
    ;;
esac
source_entry='^([a-z0-9_-]+=)?https://[^[:space:]"\{}]+\{commit\}[^[:space:]"\{}]*$'
read -ra entries <<< "$sources"
for value in ${entries[@]+"${entries[@]}"}; do
  [[ "$value" =~ $source_entry ]] || problem "SOURCES: $value must be https://…{commit}…, or <worker>= and that"
done
for value in "$admin" "$alert_to" "$alert_from" "$site_url"; do
  case "$value" in
    *[@./]example.com) problem "$value is still the example" ;;
  esac
done
[ -z "$wrong" ] || fail "$settings needs changing:$wrong"

# Wrangler's own sign-in can't read a domain's Email Sending settings, which the deploy checks.
[ -n "${CLOUDFLARE_API_TOKEN:-}" ] || [ "$dry_run" = true ] \
  || fail "set CLOUDFLARE_API_TOKEN to an API token for that account (README.md lists what it needs)"

command -v bynk > /dev/null || fail "Bynk isn't installed: see https://bynk-lang.dev"
needs=$(cat "$here/BYNK_VERSION")
has=$(bynk --version | awk '{ print $2 }')
if ! awk -v has="$has" -v needs="$needs" 'BEGIN {
  gsub(/[^0-9.].*/, "", has); sub(/^v/, "", needs)
  split(has, h, "."); split(needs, n, ".")
  for (i = 1; i <= 3; i++) if (h[i] + 0 != n[i] + 0) exit (h[i] + 0 < n[i] + 0)
}'; then
  fail "Bynk Faults needs Bynk $needs or later, and this is $has"
fi

# A copy is built, so this checkout stays clean and one checkout can serve many copies.
work=$(mktemp -d)
keep_lock() {
  status=$?
  # Also after a failure: what was created on Cloudflare must not be forgotten.
  if [ -f "$work/bynk.deploy.lock" ] && ! cmp -s "$work/bynk.deploy.lock" "$lock"; then
    cp "$work/bynk.deploy.lock" "$lock"
    echo "Updated $lock. Commit it."
  fi
  rm -rf "$work"
  exit "$status"
}
trap keep_lock EXIT
for part in assets embeds migrations src bynk.schema.lock; do cp -R "$here/$part" "$work/"; done
if [ -f "$lock" ]; then cp "$lock" "$work/bynk.deploy.lock"; fi
# The lock alone doesn't say so: one that failed halfway has a lock and no access key.
first=true
if [ -f "$lock" ] && grep -q '^deployed = true' "$lock"; then first=false; fi

# Each setting replaces its line in bynk.toml. The values were checked above, and go in by
# environment because awk would read a backslash in a -v value.
ADMIN="$admin" ALERT_TO="$alert_to" ALERT_FROM="$alert_from" SITE_URL="$site_url" \
  SITE_NAME="$site_name" ACCOUNT_ID="$account_id" SOURCES="$sources" awk -v names="$names" '
    BEGIN { count = split(names, list, " ") }
    { for (i = 1; i <= count; i++) if (index($0, list[i] " = ") == 1) {
        print list[i] " = \"" ENVIRON[list[i]] "\""; done++; next }
      print }
    END { exit done != count }' "$here/bynk.toml" > "$work/bynk.toml" \
  || fail "bynk.toml doesn't set each of $names once"

# Served in one place: at SITE_URL, not on workers.dev as well. The deploy attaches the
# domain to the Worker.
case "$site_url" in
  *.workers.dev) own_domain=false ;;
  *)
    own_domain=true
    domain="${site_url#https://}" awk '
      { print }
      $0 == "[deploy.workers.bynk-faults]" {
        print "custom_domains = [\"" ENVIRON["domain"] "\"]"; done++ }
      END { exit done != 1 }' "$work/bynk.toml" > "$work/bynk.toml.new" \
      || fail "bynk.toml doesn't name the bynk-faults Worker once"
    mv "$work/bynk.toml.new" "$work/bynk.toml"
    printf '\n[workers]\nworkers_dev = false\n' >> "$work/bynk.toml"
    ;;
esac
export CLOUDFLARE_ACCOUNT_ID="$account_id"
show_key() {
  echo
  echo "Your access key, to sign in at $site_url. Save it, because it can't be read back:"
  echo
  echo "  $1"
  echo
}
new_access_key() { od -An -N32 -tx1 /dev/urandom | tr -d ' \n'; }

# Asked for now, so that a wrong address stops this before anything is deployed.
if [ "$new_webhook" = true ] && [ "$dry_run" = false ]; then
  if [ -z "$webhook_url" ] && [ -t 0 ]; then
    # Hidden as it is typed or pasted, as a key would be.
    read -rsp "The address to send new faults to (https://…), which isn't shown: " webhook_url
    echo
  fi
  # Not repeated in the message: an address can hold a token.
  [[ "$webhook_url" =~ ^https://[^[:space:]]+$ ]] \
    || fail "--new-webhook needs an https:// address, typed in or in WEBHOOK_URL"
fi

cd "$work"
# Refused by Bynk too, but only after an access key was shown that nothing would use.
case " ${options[*]-} " in
  *" --yes "* | *" -y "*) ;;
  *) [ -t 0 ] || [ "$dry_run" = true ] || fail "add --yes to deploy where nobody can answer Bynk's question" ;;
esac
if [ -t 0 ] && [ "$dry_run" = false ]; then
  echo "If Bynk asks for READ_KEY, WEBHOOK_URL or WEBHOOK_KEY, press Enter: they have options of their own."
fi
if [ "$first" = true ] && [ "$dry_run" = false ]; then
  # Shown before the deploy, so that one that stops halfway can't lose it. If it stops
  # before the key is stored, the next run makes another.
  key=$(new_access_key)
  show_key "$key"
  ACCESS_KEY="$key" bynk deploy . ${options[@]+"${options[@]}"}
  # Again, below everything the deploy printed.
  show_key "$key"
  echo "Deployed. Sign in at $site_url and press \"Send a test fault\"."
  if [ "$own_domain" = true ]; then
    echo "A new domain can take a few minutes to answer."
  fi
else
  bynk deploy . ${options[@]+"${options[@]}"}
  if [ "$new_key" = true ] && [ "$dry_run" = false ]; then
    key=$(new_access_key)
    printf '%s' "$key" | npx --yes wrangler secret put ACCESS_KEY --name bynk-faults
    # A cookie outlives the key it was given for, so a new session key signs everyone out.
    head -c 32 /dev/urandom | base64 | tr '+/' '-_' | tr -d '=\n' \
      | npx --yes wrangler secret put SESSION_KEY --name bynk-faults
    show_key "$key"
  fi
fi
if [ "$new_read_key" = true ] && [ "$dry_run" = false ]; then
  key=$(new_access_key)
  printf '%s' "$key" | npx --yes wrangler secret put READ_KEY --name bynk-faults
  echo
  echo "The read-only API's key, for tools. Save it, because it can't be read back:"
  echo
  echo "  $key"
  echo
fi
if [ "$new_webhook" = true ] && [ "$dry_run" = false ]; then
  key="whsec_$(head -c 32 /dev/urandom | base64 | tr -d '\n')"
  # The address goes last, because webhooks are on once it is there.
  printf '%s' "$key" | npx --yes wrangler secret put WEBHOOK_KEY --name bynk-faults
  printf '%s' "$webhook_url" | npx --yes wrangler secret put WEBHOOK_URL --name bynk-faults
  echo
  echo "The webhooks' signing key, for the receiver. Save it, because it can't be read back:"
  echo
  echo "  $key"
  echo
fi
if [ "$no_webhook" = true ] && [ "$dry_run" = false ]; then
  # With nothing to read an answer from, Wrangler deletes without asking.
  # It refuses to delete one that isn't there.
  stored=$(npx --yes wrangler secret list --name bynk-faults < /dev/null)
  for name in WEBHOOK_URL WEBHOOK_KEY; do
    case "$stored" in
      *"\"$name\""*) npx --yes wrangler secret delete "$name" --name bynk-faults < /dev/null ;;
    esac
  done
  echo "Webhooks are off."
fi
