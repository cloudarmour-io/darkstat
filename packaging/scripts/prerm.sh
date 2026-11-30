#!/bin/sh
set -e

case "${1:-}" in
  upgrade|1)
    # Keep an active service running across the file replacement. The
    # post-install hook uses try-restart to load the new executable.
    ;;
  *)
    if command -v systemctl >/dev/null 2>&1 &&
       [ -d "${SYSTEMD_RUNTIME_DIR:-/run/systemd/system}" ]; then
      systemctl stop darkstat-nw >/dev/null 2>&1 || true
      systemctl disable darkstat-nw >/dev/null 2>&1 || true
    fi
    ;;
esac
