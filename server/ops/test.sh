#!/usr/bin/env bash
# Proves backup.sh and restore.sh on a throwaway copy of PGDATABASE.
# Run as a PostgreSQL role that can create databases. Nothing is left behind.
set -euo pipefail
export LC_ALL=C TZ=UTC
here=$(cd "$(dirname "$0")" && pwd)
source=${PGDATABASE:-smartsec}
db="opstest_$$"
work=$(mktemp -d)
sql() { psql -XqtA -v ON_ERROR_STOP=1 "$@"; }
clean() {
  sql -d postgres -c "select datname from pg_database where datname like '$db%'" \
    | while read -r d; do sql -d postgres -c "drop database \"$d\" with (force)"; done
  rm -rf "$work"
}
trap clean EXIT
ok() { echo "ok - $*"; }
no() { echo "NOT OK - $*" >&2; exit 1; }
refused() { local what=$1; shift; if "$@" > "$work/out" 2>&1; then no "$what"; fi; ok "$what"; }

# Every row of every table, as one fingerprint.
print() {
  local t
  for t in $(sql -d "$1" -c "select tablename from pg_tables where schemaname = 'public' and tablename not in ('sessions', 'enrolment_codes') order by 1"); do
    echo "$t $(sql -d "$1" -c "select count(*) || ' ' || coalesce(md5(string_agg(h, '' order by h)), '-') from (select md5(x::text) h from \"$t\" x) q")"
  done
}

export BACKUP_DIR=$work/backups BACKUP_COPY_DIR=$work/other
mkdir "$BACKUP_DIR" "$BACKUP_COPY_DIR"
age-keygen -o "$work/key" 2>/dev/null
age-keygen -o "$work/wrong-key" 2>/dev/null
BACKUP_KEY=$(age-keygen -y "$work/key"); export BACKUP_KEY
owner=$(sql -d postgres -c "select pg_get_userbyid(datdba) from pg_database where datname = '$source'")
export SMARTSEC_DB_USER=$owner

sql -d postgres -c "create database \"$db\" owner \"$owner\""
pg_dump -Fc --no-owner --no-privileges "$source" | pg_restore -d "$db" --no-owner --role="$owner" --exit-on-error
export PGDATABASE=$db
# A picture-sized random file: binary data must survive too.
sql -d "$db" -c "insert into files (id, kind, content_type, bytes, created_by, created_at)
  select 'opstest', 'portrait', 'image/jpeg', string_agg(decode(md5(random()::text), 'hex'), ''), 'test', now()
  from generate_series(1, 60000)"
print "$db" > "$work/before"

# Old backups, to see what is kept.
old() { local f; f="smartsec-$(date -d "$1" +%Y%m%dT%H%M%SZ).dump.age"; touch "$BACKUP_DIR/$f" "$BACKUP_DIR/$f.sha256"; echo "$BACKUP_DIR/$f"; }
recent=$(old "-29 days")
month=$(date -d "$(date +%Y-%m-01) -3 months" +%Y-%m)
first=$(old "$month-02 02:00"); second=$(old "$month-03 02:00")
ancient=$(old "-14 months")

"$here/backup.sh"
file=$(find "$BACKUP_DIR" -name '*.age' -size +1k)
[[ -s $file && -s $BACKUP_COPY_DIR/${file##*/} && -s $BACKUP_DIR/last-success ]] || no "a backup in both places"
ok "a backup in both places"
[[ -e $recent && -e $first && ! -e $second && ! -e $ancient ]] || no "keeps recent days and one a month"
ok "keeps recent days and one a month"
[[ $(stat -c %a "$file") == 600 ]] || no "only its owner may read it"
if grep -qa "PGDMP" "$file"; then no "is encrypted"; fi
ok "is encrypted and private"
[[ -z $(find "$BACKUP_DIR" -name '.work.*') ]] || no "leaves nothing readable behind"

refused "a missing second disk is reported" env BACKUP_COPY_DIR="$work/unplugged" "$here/backup.sh"
refused "an unreachable database is reported" env PGDATABASE=opstest_nowhere "$here/backup.sh"
mkdir "$work/bin"; printf '#!/bin/sh\necho "pg_dump (PostgreSQL) 99.1"\n' > "$work/bin/pg_dump"; chmod +x "$work/bin/pg_dump"
refused "tools of another version are refused" env PATH="$work/bin:$PATH" "$here/backup.sh"
refused "the secret key is not accepted on the server" env BACKUP_KEY="$(tail -1 "$work/key")" "$here/backup.sh"
refused "the wrong key opens nothing" "$here/restore.sh" --check "$file" "$work/wrong-key"
cp "$file" "$work/bad.age"; printf 'x' | dd of="$work/bad.age" bs=1 seek=5000 conv=notrunc status=none
refused "a damaged backup is refused" "$here/restore.sh" --check "$work/bad.age" "$work/key"

"$here/restore.sh" --check "$file" "$work/key"
[[ $(sql -d postgres -c "select count(*) from pg_database where datname like '$db%'") == 1 ]] || no "the check cleans up"
ok "the check cleans up"

# The accident.
sql -d "$db" -c "truncate appointments, files cascade; update accounts set secret_hash = 'x'"
sql -d "$db" -c "select pg_sleep(20)" > /dev/null & sleeper=$!
sleep 1
refused "a database in use is not replaced" "$here/restore.sh" --replace "$file" "$work/key"
sql -d postgres -c "select pg_terminate_backend(pid) from pg_stat_activity where datname = '$db'" > /dev/null
wait $sleeper 2>/dev/null || true
"$here/restore.sh" --replace "$file" "$work/key"
print "$db" > "$work/after"
diff "$work/before" "$work/after" || no "everything is back, byte for byte"
ok "everything is back, byte for byte"
[[ $(sql -d "$db" -c "select count(*) from sessions") == 0 ]] || no "everyone signs in again"
ok "everyone signs in again"
[[ $(sql -d postgres -c "select count(*) from pg_database where datname like '${db}_before%'") == 1 ]] || no "the previous database is kept"
ok "the previous database is kept"
refused "the audit log is still protected" sql -d "$db" -c "delete from audit"
[[ $(sql -d "$db" -c "select count(*) from pg_tables where schemaname = 'public' and tableowner <> '$owner'") == 0 ]] || no "the server owns its tables"
ok "the server owns its tables"
