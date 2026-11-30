#!/bin/sh
set -eu

DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/.." && pwd)

cd "$ROOT"

"$DIR/test-defaults.sh"
"$DIR/test-traffic.sh"
"$DIR/test-host-trim.sh"
sh "$DIR/test-memory-eviction.sh"
"$DIR/test-wrapper.sh"
"$DIR/test-help.sh"
sh "$DIR/test-maintenance.sh"
sh "$DIR/test-http-guardrails.sh"
sh "$DIR/test-packaging-lifecycle.sh"
