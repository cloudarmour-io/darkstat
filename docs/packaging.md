# Packaging and Service Configuration

The supported package build uses nfpm and `packaging/nfpm.yaml`. The older
Debian build files (`debian/control`, `debian/rules`, and the legacy `darkstat`
package layout) are not used by this nfpm package. The package does ship the
wrapper, default configuration, and systemd unit from `debian/`, plus lifecycle
scripts from `packaging/scripts/`.

## Files and installed paths

- `packaging/nfpm.yaml` lists package contents and lifecycle scripts.
- `debian/darkstat-nw-wrapper` reads the environment file and builds the
  daemon's command line.
- `debian/darkstat-nw.default` is installed as `/etc/default/darkstat-nw` and
  is marked `config|noreplace`, preserving local edits across upgrades.
- `debian/darkstat-nw.service` runs the wrapper as root; darkstat opens packet
  capture sockets and then drops privileges to `darkstat-nw`.
- `packaging/scripts/postinst.sh`, `prerm.sh`, and `postrm.sh` handle package
  installation, removal, and purge behavior.

## Configuration fields

Edit `/etc/default/darkstat-nw`. Every active field below is read by the
wrapper and mapped to a daemon option or wrapper behavior:

| Setting | Purpose |
| --- | --- |
| `START_DARKSTAT` | Start darkstat for `1`, `yes`, `true`, `TRUE`, `Yes`, or `YES`; any other value makes the wrapper exit successfully without starting it. |
| `INTERFACES` | Space-separated interfaces passed as repeated `-i` options. Blank means detect the interface from the default route. |
| `PORT` | HTTP port (`-p`); package default is `1667`. |
| `BINDADDR` | Space-separated listener addresses passed as repeated `-b` options. Package default is `127.0.0.1`. |
| `BASE_PATH` | UI path prefix passed to `--base`. |
| `HOSTS_MAX`, `HOSTS_KEEP` | Host-table limit and post-trim target. |
| `PORTS_MAX`, `PORTS_KEEP` | Per-host port-table limit and post-trim target. |
| `HIGHEST_PORT` | Highest port number to record. |
| `HOST_RETENTION_HOURS` | Age after which inactive host records may be removed. |
| `MEM_LIMIT_MB` | Approximate host-table memory target; `0` disables it. |
| `API_KEY` | MD5 hex digest of the HTTP Basic password; blank means no digest is configured. |
| `EXTRA_OPTS` | Additional daemon arguments, subject to shell word splitting and pathname expansion; no shell `eval` is performed. |

The shipped defaults are in `debian/darkstat-nw.default`; they are not all the
same as the wrapper's fallback values. In particular, the shipped config uses
`HOST_RETENTION_HOURS=1` and `MEM_LIMIT_MB=256`, while the wrapper fallbacks
are 168 hours and no memory limit. Clearing a value can therefore select a
daemon default or omit that option. Leave `BINDADDR` set to `127.0.0.1` unless
you intentionally want a different listener: if it is blank, the wrapper
omits `-b` and darkstat's default is a wildcard listener.

Only loopback binds (`127.0.0.0/8` and `::1`) are exempt from authentication.
Every other bind, including private LAN and wildcard addresses, requires a
valid `API_KEY`; with no key, those listeners respond with 401. The key must
be exactly 32 hexadecimal characters. See [auth.md](auth.md) for password
generation and transport-security guidance.

If `INTERFACES` is blank, the install script attempts to find the first
interface on the default route and writes it into the config. At service start,
the wrapper repeats that detection if the value remains blank. If no route is
available, it exits with an error; systemd retries failures after five seconds
because the unit uses `Restart=on-failure`.

## Install, upgrade, and service lifecycle

On a new install, the post-install script creates the `darkstat-nw` system
account and state directory and enables the unit. It prints the command to
start the service but does not start it automatically, so the operator can
review interface and bind settings first. Start or restart it with:

```sh
sudo systemctl start darkstat-nw.service
sudo systemctl restart darkstat-nw.service
sudo systemctl status darkstat-nw.service
```

The unit runs with `Restart=on-failure`, not `always`. Setting
`START_DARKSTAT=false` makes the wrapper exit successfully and does not trigger
systemd retries. On package upgrades, the pre-remove hook leaves an active
service running and the post-install hook uses `try-restart` to load the new
files. Removing the package stops and disables the unit; purging it also
deletes `/var/lib/darkstat-nw` and removes the service account and group.
