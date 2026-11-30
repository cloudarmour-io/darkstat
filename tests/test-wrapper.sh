#!/bin/sh
set -eu

require_line() {
  file=$1
  line=$2
  if ! grep -Fxq -- "$line" "$file"; then
    echo "missing expected line in $file: $line" >&2
    exit 1
  fi
}

require_line debian/darkstat-nw-wrapper ': "${HOSTS_MAX:=1000}"'
require_line debian/darkstat-nw-wrapper ': "${HOSTS_KEEP:=500}"'
require_line debian/darkstat-nw-wrapper ': "${PORTS_MAX:=60}"'
require_line debian/darkstat-nw-wrapper ': "${PORTS_KEEP:=30}"'
require_line debian/darkstat-nw-wrapper ': "${HIGHEST_PORT:=65535}"'
require_line debian/darkstat-nw-wrapper ': "${HOST_RETENTION_HOURS:=168}"'
require_line debian/darkstat-nw-wrapper ': "${MEM_LIMIT_MB:=0}"'
require_line debian/darkstat-nw-wrapper ': "${API_KEY:=}"'

require_line debian/darkstat-nw-wrapper '  set -- "$@" --hosts-max "${HOSTS_MAX}"'
require_line debian/darkstat-nw-wrapper '  set -- "$@" --hosts-keep "${HOSTS_KEEP}"'
require_line debian/darkstat-nw-wrapper '  set -- "$@" --ports-max "${PORTS_MAX}"'
require_line debian/darkstat-nw-wrapper '  set -- "$@" --ports-keep "${PORTS_KEEP}"'
require_line debian/darkstat-nw-wrapper '  set -- "$@" --highest-port "${HIGHEST_PORT}"'
require_line debian/darkstat-nw-wrapper '  set -- "$@" --host-retention-hours "${HOST_RETENTION_HOURS}"'
require_line debian/darkstat-nw-wrapper '  set -- "$@" --mem-limit-mb "${MEM_LIMIT_MB}"'
require_line debian/darkstat-nw-wrapper '  set -- "$@" --api-key-md5 "${API_KEY}"'

require_line debian/darkstat-nw-wrapper ': "${PORT:=1667}"'
if grep -q 'PORT:=667}' debian/darkstat-nw-wrapper; then
  echo "wrapper PORT fallback must be 1667" >&2
  exit 1
fi

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/darkstat-wrapper.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT INT TERM
cat >"$tmpdir/darkstat" <<'STUB'
#!/bin/sh
printf '%s\n' "$@"
STUB
chmod +x "$tmpdir/darkstat"

args=$(DARKSTAT_BIN="$tmpdir/darkstat" \
  START_DARKSTAT=true \
  INTERFACES='enp0s3 enp0s8' \
  PORT=1667 \
  BINDADDR='127.0.0.1 192.168.0.108' \
  BASE_PATH=/ \
  HOSTS_MAX=1000 \
  HOSTS_KEEP=500 \
  PORTS_MAX=60 \
  PORTS_KEEP=30 \
  HIGHEST_PORT=65535 \
  HOST_RETENTION_HOURS=1 \
  MEM_LIMIT_MB=256 \
  API_KEY=81dc9bdb52d04dc20036dbd8313ed055 \
  EXTRA_OPTS='--no-dns --local-only' \
  sh debian/darkstat-nw-wrapper)

require_arg() {
  if ! printf '%s\n' "$args" | grep -Fxq -- "$1"; then
    echo "wrapper did not pass expected argument: $1" >&2
    exit 1
  fi
}

for arg in --no-daemon --syslog --user darkstat-nw -i enp0s3 -i enp0s8 \
  -p 1667 -b 127.0.0.1 -b 192.168.0.108 --base / \
  --hosts-max 1000 --hosts-keep 500 --ports-max 60 --ports-keep 30 \
  --highest-port 65535 --host-retention-hours 1 --mem-limit-mb 256 \
  --api-key-md5 81dc9bdb52d04dc20036dbd8313ed055 --no-dns --local-only; do
  require_arg "$arg"
done

disabled_output=$(START_DARKSTAT=false DARKSTAT_BIN="$tmpdir/darkstat" \
  INTERFACES=enp0s3 sh debian/darkstat-nw-wrapper 2>/dev/null)
if [ -n "$disabled_output" ]; then
  echo "wrapper invoked darkstat with START_DARKSTAT=false" >&2
  exit 1
fi
