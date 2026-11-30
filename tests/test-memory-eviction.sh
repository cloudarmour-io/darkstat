#!/bin/sh
set -eu

if [ ! -x ./darkstat ]; then
  echo "darkstat binary not found; run make first" >&2
  exit 1
fi

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/darkstat-memory-eviction.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT INT TERM

pcap="$tmpdir/hosts.pcap"
db="$tmpdir/out.db"

# All packets are processed in one capture-file pass, so their hosts have
# equal-age timestamps. Host-table memory pressure then evicts a large batch;
# many selected entries share hash chains. This used to leave saved chain-link
# pointers into buckets already freed earlier in the batch.
python3 - "$pcap" <<'PY'
import socket
import struct
import sys

path = sys.argv[1]
count = 12000

def ipv4(a, b, c, d):
    return bytes((a, b, c, d))

def checksum(data):
    if len(data) & 1:
        data += b"\0"
    total = sum((data[i] << 8) | data[i + 1]
                for i in range(0, len(data), 2))
    while total >> 16:
        total = (total & 0xffff) + (total >> 16)
    return (~total) & 0xffff

with open(path, "wb") as f:
    f.write(struct.pack("<IHHIIII", 0xa1b2c3d4, 2, 4, 0, 0, 65535, 1))
    dst = ipv4(192, 0, 2, 1)
    for i in range(count):
        src = ipv4(10 + (i >> 16), (i >> 8) & 0xff, i & 0xff, 1)
        udp = struct.pack("!HHHH", 10000 + (i % 50000), 53, 8, 0)
        total_len = 20 + len(udp)
        ip = struct.pack("!BBHHHBBH4s4s", 0x45, 0, total_len, i & 0xffff,
                         0, 64, socket.IPPROTO_UDP, 0, src, dst)
        ip = ip[:10] + struct.pack("!H", checksum(ip)) + ip[12:]
        frame = (b"\x00" * 12 + b"\x08\x00" + ip + udp)
        f.write(struct.pack("<IIII", i, i, len(frame), len(frame)))
        f.write(frame)
PY

./darkstat -r "$pcap" --hosts-max 20000 --hosts-keep 15000 \
  --mem-limit-mb 1 --test-reduce --export "$db"

python3 - "$db" 12000 <<'PY'
import struct
import sys

with open(sys.argv[1], "rb") as f:
    data = f.read()
count = struct.unpack("!I", data[8:12])[0]
if not 0 < count < int(sys.argv[2]):
    raise SystemExit(f"expected memory pressure to evict some hosts, got {count}")
records = data.count(b"HST\x04")
if records != count:
    raise SystemExit(f"database header says {count} hosts but contains {records}")
PY
