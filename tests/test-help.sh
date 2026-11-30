#!/bin/sh
set -eu

if [ ! -x ./darkstat ]; then
  echo "darkstat binary not found; run make first" >&2
  exit 1
fi

help=$(./darkstat --help)

printf '%s\n' "$help" | grep -Fq -- '--mem-limit-mb'
printf '%s\n' "$help" | grep -Fq -- '--api-key-md5'
printf '%s\n' "$help" | grep -Fq -- '--host-retention-hours'
printf '%s\n' "$help" | grep -Fq -- '--hosts-max'
printf '%s\n' "$help" | grep -Fq -- '--ports-keep'

if ./darkstat --api-key-md5 not-a-hash --help >/dev/null 2>&1; then
  echo "invalid API key hash was accepted" >&2
  exit 1
fi

./darkstat --api-key-md5 81DC9BDB52D04DC20036DBD8313ED055 --help >/dev/null

for option in \
  '--port 65536' \
  '--port -1' \
  '--snaplen -1' \
  '--mem-limit-mb -1' \
  '--hosts-max 4294967296'; do
  # Intentional word splitting supplies the option and value as argv entries.
  if ./darkstat $option --help >/dev/null 2>&1; then
    echo "invalid numeric option was accepted: $option" >&2
    exit 1
  fi
done
