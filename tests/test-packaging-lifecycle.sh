#!/bin/sh
set -eu

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/darkstat-lifecycle.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT INT TERM
mkdir -p "$tmpdir/bin" "$tmpdir/systemd"
cat >"$tmpdir/bin/systemctl" <<'STUB'
#!/bin/sh
printf '%s\n' "$*" >>"$SYSTEMCTL_LOG"
STUB
chmod +x "$tmpdir/bin/systemctl"
export PATH="$tmpdir/bin:$PATH"
export SYSTEMD_RUNTIME_DIR="$tmpdir/systemd"
export SYSTEMCTL_LOG="$tmpdir/systemctl.log"

sh packaging/scripts/prerm.sh upgrade old-version
if [ -e "$SYSTEMCTL_LOG" ]; then
  echo "upgrade pre-remove hook stopped or disabled the service" >&2
  exit 1
fi

sh packaging/scripts/prerm.sh remove
grep -Fxq 'stop darkstat-nw' "$SYSTEMCTL_LOG"
grep -Fxq 'disable darkstat-nw' "$SYSTEMCTL_LOG"

grep -Fq 'systemctl try-restart darkstat-nw' packaging/scripts/postinst.sh
grep -Fxq 'Restart=on-failure' debian/darkstat-nw.service
grep -Fq 'exit 0' debian/darkstat-nw-wrapper

