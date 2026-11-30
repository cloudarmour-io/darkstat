#!/bin/sh
set -eu

if grep -Fq 'hosts_db_reduce();' acct.c; then
  echo "packet accounting still runs full database maintenance" >&2
  exit 1
fi
grep -Fq 'now - last_check < 1' hosts_db.c
grep -Fq 'if (hosts_db->count_max == 0)' hosts_db.c

