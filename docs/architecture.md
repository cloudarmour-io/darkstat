# Darkstat Architecture

Darkstat captures packets, decodes them, updates in-memory statistics, and
serves a web interface and machine-readable output from an embedded HTTP
server. Live capture requires packet-capture privileges; the packaged service
starts as root so it can open capture sockets, then drops privileges to the
`darkstat-nw` account.

## Runtime flow

1. Parse and validate command-line options.
2. Start optional DNS resolution and initialize packet capture.
3. Open the HTTP listeners, then drop privileges.
4. Initialize graphs and host tables and enter the event loop.
5. The event loop polls capture, HTTP, and DNS work; it also runs periodic
   host cleanup and handles export/reset signals.

The capture input can be a live interface (`-i`) or a pcap file (`-r`). These
options are mutually exclusive. Reading a pcap is a finite offline operation;
it does not start the HTTP service.

## Data path and endpoints

Packets flow through capture, decoding, and accounting code. Accounting updates
traffic totals, graphs, and (unless disabled) host, protocol, and port tables.
The HTTP layer renders the UI and exposes `/json`, `/metrics`, and
`/graphs.xml`, along with static assets. Requests to the root page and those
endpoints use the same listener authentication policy; see [auth.md](auth.md).

The HTTP server uses a single event loop. It accepts at most 128 concurrent
connections, limits a request to 4,000 bytes, and times out inactive or
unfinished requests. These are implementation guardrails, not configuration
options.

## In-memory data and retention

The host table contains host counters, DNS names, and child tables for ports
and IP protocols. Graph history and DNS/name caches also consume memory.

- `HOSTS_MAX` triggers count-based host trimming; `HOSTS_KEEP` is the target
  number retained after trimming. If `HOSTS_KEEP` is not below a nonzero
  `HOSTS_MAX`, startup reduces it to half the maximum.
- `HOST_RETENTION_HOURS` removes hosts whose last packet was observed before
  the retention cutoff. Cleanup runs periodically, not for every packet.
- `MEM_LIMIT_MB` enables approximate host-table memory reduction. The daemon
  first frees per-host detail tables and then evicts older hosts if needed.
  This is not a hard cap on total process memory: graph history, DNS, allocator
  overhead, and other process memory are outside the estimate. `0` disables
  this limit.
- `PORTS_MAX` and `PORTS_KEEP` trim each host's port tables; `HIGHEST_PORT`
  controls which port numbers are recorded.

Host age is based on the time packets are observed, rather than packet
timestamps from an offline capture. A zero `HOST_RETENTION_HOURS` therefore
causes observed hosts to be eligible for cleanup immediately when cleanup
runs.

## Database files

`--export` writes the current host and graph state to a database file;
`--import` loads a previously exported database. Exports are written to a
temporary file and renamed into place only after a successful write, so a
failed export does not replace the prior file. The package does not configure
automatic database import/export by default.
