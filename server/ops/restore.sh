#!/usr/bin/env bash
# Opens a backup made by backup.sh.
#
#   restore.sh --check BACKUP KEY_FILE   proves that a backup works: restores it
#                                        in a separate database, then removes it
#   restore.sh --replace BACKUP KEY_FILE puts it in service. Stop the server
#                                        first. The present database is renamed,
#                                        never erased.
#
# KEY_FILE is the secret key (AGE-SECRET-KEY-1...) that the ministry keeps.
# Run it as a PostgreSQL role that can create databases (postgres).
#   PGDATABASE       the database (default: smartsec); other libpq variables too
#   SMARTSEC_DB_USER the role the server uses (default: smartsec)
set -euo pipefail
umask 077
export LC_ALL=C TZ=UTC

target=${PGDATABASE:-smartsec}
role=${SMARTSEC_DB_USER:-smartsec}
unset PGDATABASE

say() { echo "restore: $*"; }
fail() { say "FAILED: $*" >&2; exit 1; }
[[ $# == 3 && ( $1 == --check || $1 == --replace ) ]] \
  || { sed -n '4,16s/^# \{0,1\}//p' "$0" >&2; exit 2; }
mode=$1 file=$2 key=$3
[[ -r $file ]] || fail "cannot read $file"
[[ -r $key ]] || fail "cannot read $key"
[[ $target =~ ^[a-z_][a-z0-9_]{0,40}$ && $role =~ ^[a-z_][a-z0-9_]{0,60}$ ]] \
  || fail "unexpected database or role name"

if [[ -r $file.sha256 ]]; then
  [[ $(cut -d' ' -f1 "$file.sha256") == $(sha256sum "$file" | cut -d' ' -f1) ]] \
    || fail "$file was damaged since it was made"
fi

ask() { psql --no-psqlrc --quiet --tuples-only --no-align --set=ON_ERROR_STOP=1 "$@"; }
# Tools of another version speak to this server in words it does not know.
server_major=$(ask --dbname=postgres --command "select current_setting('server_version_num')::int / 10000") \
  || fail "the database does not answer"
[[ $(pg_restore --version) =~ \)\ ([0-9]+) && ${BASH_REMATCH[1]} == "$server_major" ]] \
  || fail "PostgreSQL is version $server_major: put the tools of that version first in PATH"

stamp=$(date +%Y%m%d_%H%M%S)
fresh="${target}_new_$stamp"

ask --dbname=postgres --command="create database \"$fresh\" owner \"$role\" template template0 encoding 'UTF8'"
drop() { ask --dbname=postgres --command="drop database if exists \"$fresh\"" || true; }
trap drop EXIT

age --decrypt --identity "$key" "$file" \
  | pg_restore --dbname="$fresh" --no-owner --no-privileges --role="$role" \
      --single-transaction --exit-on-error \
  || fail "the backup could not be opened or restored; nothing was changed"

[[ $(ask --dbname="$fresh" --command="select count(*) from accounts where role = 'superAdmin'") -gt 0 ]] \
  || fail "this backup has no super-admin account"
say "restored: $(ask --dbname="$fresh" --field-separator=', ' --command="
  select (select count(*) from accounts) || ' accounts',
         (select count(*) from people) || ' people',
         (select count(*) from appointments) || ' appointments',
         (select count(*) from files) || ' files',
         'last action ' || coalesce((select max(at)::text from audit), 'none')")"

if [[ $mode == --check ]]; then
  say "this backup works; the server's database was not touched"
  exit 0
fi

# Nobody comes back signed in: a tablet or a person taken away after the backup
# would be let in again.
ask --dbname="$fresh" --command="delete from sessions; delete from enrolment_codes"
ask --dbname="$fresh" --command="analyze"

if [[ $(ask --dbname=postgres --command="select count(*) from pg_database where datname = '$target'") == 1 ]]; then
  [[ $(ask --dbname=postgres --command="select count(*) from pg_stat_activity where datname = '$target'") == 0 ]] \
    || fail "the server is still using $target: stop it first; nothing was changed"
  ask --dbname=postgres --single-transaction \
    --command="alter database \"$target\" rename to \"${target}_before_$stamp\"" \
    --command="alter database \"$fresh\" rename to \"$target\""
  say "the previous database is kept as ${target}_before_$stamp"
else
  ask --dbname=postgres --command="alter database \"$fresh\" rename to \"$target\""
fi
trap - EXIT
say "$target is back. Start the server, then look at « Comptes et rôles » and « Appareils »:"
say "what was removed after this backup has to be removed again. Everyone signs in again."
