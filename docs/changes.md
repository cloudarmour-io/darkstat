# Changes in This Branch

This page summarizes the branch-specific behavior and packaging work. For
runtime design see [architecture.md](architecture.md); for service setup and
configuration see [packaging.md](packaging.md).

## Runtime and HTTP

- Added host inactivity retention and approximate host-table memory reduction,
  alongside existing count-based host and port trimming.
- Throttled host-table maintenance instead of performing full cleanup for each
  packet; host age is updated for both packet endpoints.
- Added per-listener authentication: loopback is exempt and all other bind
  addresses require a configured MD5 password digest.
- Added strict API hash validation, HTTP connection/request guardrails, and
  exact matching for `/json`, `/metrics`, and `/graphs.xml` routes.
- Made database exports write to a temporary file and replace the prior export
  only after a successful write.
- Tightened numeric option validation and corrected the accepted port range.

## Packaging

- Added the `darkstat-nw` wrapper, environment-file defaults, and systemd unit
  for the nfpm package.
- Added package lifecycle handling for initial install, upgrades, removal, and
  purge. The unit restarts only after failures; upgrades use `try-restart`.
- Documented the shipped settings, API authentication, service startup, and
  interface auto-detection in [packaging.md](packaging.md).

## Tests

`make check` runs the C unit tests and shell integration tests. Coverage includes
default configuration, wrapper argument mapping, numeric/API-key validation,
traffic replay, host trimming and memory eviction, HTTP policy helpers, and
package lifecycle behavior. The memory eviction regression verifies that the
export's host count matches the actual host records after a pressured trim.
