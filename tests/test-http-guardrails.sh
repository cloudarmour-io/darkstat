#!/bin/sh
set -eu

grep -Fq '#define MAX_HTTP_CONNECTIONS 128' http.c
grep -Fq 'http_connection_is_allowed(sock, connection_count' http.c
grep -Fq 'http_fd_is_selectable(sockin)' http.c
grep -Fq 'http_request_deadline_expired(now, conn->accepted_mono' http.c
grep -Fq 'http_path_equals(safe_url, "/json")' http.c

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/darkstat-http-policy.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT INT TERM
${CC:-cc} -std=c99 -I. tests/http-policy-test.c -o "$tmpdir/http-policy-test"
"$tmpdir/http-policy-test"

