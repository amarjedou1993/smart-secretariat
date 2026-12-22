#!/usr/bin/env bash
# An encrypted copy of the whole database: records, pictures, speeches, voice
# notes and the audit log. Nothing else needs a backup, except the pepper,
# which must be kept somewhere else (see README.md).
#
# The server only holds the key that closes a backup (age, public key). The key
# that opens it stays with the ministry, away from this machine: someone who
# steals the machine or the backup disk cannot read them.
#
#   PGDATABASE       the database (default: smartsec); other libpq variables too
#   BACKUP_DIR       where backups go
#   BACKUP_KEY       the public key, age1...
#   BACKUP_COPY_DIR  optional: a second place, on ANOTHER disk or machine
#   BACKUP_DAYS, BACKUP_MONTHS   what to keep: every backup of the last 30 days,
#                    then the first of each month for 12 months
set -euo pipefail
umask 077
export LC_ALL=C TZ=UTC

export PGDATABASE=${PGDATABASE:-smartsec}
dir=${BACKUP_DIR:?BACKUP_DIR is missing}
key=${BACKUP_KEY:?BACKUP_KEY is missing}
copy=${BACKUP_COPY_DIR:-}
days=${BACKUP_DAYS:-30}
months=${BACKUP_MONTHS:-12}

say() { echo "backup: $*"; }
fail() { say "FAILED: $*" >&2; exit 1; }

[[ $key == age1* ]] || fail "BACKUP_KEY must be the public key (age1...), never the secret one"
[[ $days =~ ^[1-9][0-9]*$ && $months =~ ^[0-9]+$ ]] || fail "BACKUP_DAYS or BACKUP_MONTHS is not a number"
mkdir -p "$dir"
exec 9>"$dir/.lock"
flock -n 9 || fail "another backup is running"

# Tools of another version make copies this server cannot take back: better to
# know it today.
server_major=$(psql -XqtA -c "select current_setting('server_version_num')::int / 10000") \
  || fail "the database does not answer"
[[ $(pg_dump --version) =~ \)\ ([0-9]+) && ${BASH_REMATCH[1]} == "$server_major" ]] \
  || fail "PostgreSQL is version $server_major: put the tools of that version first in PATH"

name="smartsec-$(date +%Y%m%dT%H%M%SZ).dump.age"
work=$(mktemp -d "$dir/.work.XXXXXX")
trap 'rm -rf "$work"' EXIT

# The copy is read back in full before it is encrypted, so that a damaged one
# is known today and not on the day it is needed.
mkfifo "$work/check"
pg_restore --format=custom --file=/dev/null < "$work/check" & checker=$!
pg_dump --format=custom --no-owner --no-privileges \
  | tee "$work/check" \
  | age --encrypt --recipient "$key" --output "$work/$name" \
  || { kill "$checker" 2>/dev/null || true; fail "the database could not be copied"; }
wait "$checker" || fail "the copy cannot be read back"
(cd "$work" && sha256sum "$name" > "$name.sha256")

# Only a finished backup gets its real name.
publish() {
  local to=$1
  mkdir -p "$to"
  cp "$work/$name" "$to/.$name.part"
  (cd "$to" && sed "s/  .*/  .$name.part/" "$work/$name.sha256" | sha256sum --check --quiet) \
    || return 1
  sync "$to/.$name.part"
  mv "$to/.$name.part" "$to/$name"
  cp "$work/$name.sha256" "$to/$name.sha256"
}

# Runs only after a good backup: a broken server never erases its past.
forget_old() {
  local to=$1 limit month_limit f stamp month kept=" "
  limit=$(date -d "-$days days" +%Y%m%dT%H%M%SZ)
  month_limit=$(date -d "$(date +%Y-%m-01) -$months months" +%Y%m)
  for f in "$to"/smartsec-????????T??????Z.dump.age; do
    [[ -e $f ]] || continue
    stamp=${f##*/smartsec-}; stamp=${stamp%.dump.age}
    month=${stamp:0:6}
    [[ $stamp > $limit ]] && continue
    if [[ $month > $month_limit && $kept != *" $month "* ]]; then
      kept+="$month "
      continue
    fi
    rm -f "$f" "$f.sha256"
  done
}

publish "$dir" || fail "could not write in $dir"
forget_old "$dir"
size=$(du -h "$dir/$name" | cut -f1)
if [[ -n $copy ]]; then
  [[ $(realpath -m "$copy") != $(realpath "$dir") ]] || fail "BACKUP_COPY_DIR is BACKUP_DIR"
  # A disk that is not plugged in must not look like a success.
  [[ -d $copy ]] || fail "$dir/$name is good, but the second place $copy is not there"
  publish "$copy" || fail "$dir/$name is good, but could not be copied to $copy"
  forget_old "$copy"
fi
date +%Y-%m-%dT%H:%M:%SZ > "$dir/last-success"
say "$name ($size) is complete"
