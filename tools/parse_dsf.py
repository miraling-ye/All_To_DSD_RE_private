#!/usr/bin/env python3
"""Independent DSF parser / structural checker.

Deliberately does not use ffprobe or any player: the point is to compare the
container field by field and the DATA payload byte for byte against a reference,
so that "the file plays" and "the file's bytes are what the chain produced"
stay separate judgements.

DSF layout (DSD Sound File):
    offset 0   'DSD '  28-byte header  : chunk size, total size, metadata pointer
    offset 28  'fmt '  52-byte header  : version, format id, channel type,
                                        channel num, sampling frequency,
                                        bits per sample, sample count,
                                        block size per channel, reserved
    offset 80  'data'  12-byte header  : chunk size, total size
    offset 92  payload
    metadata (ID3v2) usually at the end, pointed to by the 'DSD ' header
"""
import hashlib
import json
import struct
import sys


def parse(path):
    d = open(path, "rb").read()
    f = {"file_size": len(d)}
    if d[0:4] != b"DSD ":
        raise ValueError("not a DSF file (no 'DSD ' at 0)")
    f["dsd_chunk_size"] = struct.unpack_from("<Q", d, 4)[0]
    f["dsd_total_size"] = struct.unpack_from("<Q", d, 12)[0]
    f["metadata_offset"] = struct.unpack_from("<Q", d, 20)[0]

    if d[28:32] != b"fmt ":
        raise ValueError("no 'fmt ' at 28")
    # The fmt chunk size counts its own 12-byte header, so the fields start at
    # 28+12 = 40 (not 48).  Verified against the writer's own layout notes in
    # src/dsf.cpp lines 16-27.
    f["fmt_chunk_size"] = struct.unpack_from("<Q", d, 32)[0]
    f["format_version"] = struct.unpack_from("<I", d, 40)[0]
    f["format_id"] = struct.unpack_from("<I", d, 44)[0]
    f["channel_type"] = struct.unpack_from("<I", d, 48)[0]
    f["channel_num"] = struct.unpack_from("<I", d, 52)[0]
    f["sampling_frequency"] = struct.unpack_from("<I", d, 56)[0]
    f["bits_per_sample"] = struct.unpack_from("<I", d, 60)[0]
    f["sample_count"] = struct.unpack_from("<Q", d, 64)[0]
    f["block_size_per_channel"] = struct.unpack_from("<I", d, 72)[0]
    f["fmt_reserved"] = struct.unpack_from("<I", d, 76)[0]

    data_off = 28 + f["fmt_chunk_size"]
    if d[data_off:data_off + 4] != b"data":
        raise ValueError("no 'data' at %d" % data_off)
    f["data_offset"] = data_off
    f["data_chunk_size"] = struct.unpack_from("<Q", d, data_off + 4)[0]
    # the writer emits only the chunk-size u64; there is no separate total-size
    # field, and the payload starts right after it
    payload = d[data_off + 12:]
    f["data_payload_size"] = len(payload)
    f["data_payload_sha256"] = hashlib.sha256(payload).hexdigest()
    f["data_blocks"] = (len(payload) // 4096) if 4096 else 0
    f["data_payload_tail"] = len(payload) % 4096
    f["payload"] = payload
    meta = f["metadata_offset"]
    f["metadata_size"] = (len(d) - meta) if meta and meta < len(d) else 0
    if f["metadata_size"]:
        if d[meta:meta + 3] == b"ID3":
            f["metadata_kind"] = "ID3v2"
            sz = d[meta + 6] << 21 | d[meta + 7] << 14 | d[meta + 8] << 7 | d[meta + 9]
            f["metadata_declared"] = sz + 10
        else:
            f["metadata_kind"] = "unknown"
    else:
        f["metadata_kind"] = "none"
    return f


def split_blocks(payload, nch):
    """Split a DSF DATA payload into per-channel block streams."""
    nblk = len(payload) // (4096 * nch)
    out = [[] for _ in range(nch)]
    for b in range(nblk):
        for c in range(nch):
            off = (b * nch + c) * 4096
            out[c].append(payload[off:off + 4096])
    return [b"".join(x) for x in out]


def cmp_struct(a, b, keys=None):
    keys = keys or ["file_size", "dsd_chunk_size", "dsd_total_size",
                    "metadata_offset", "fmt_chunk_size", "fmt_total_size",
                    "format_version", "format_id", "channel_type",
                    "channel_num", "sampling_frequency", "bits_per_sample",
                    "sample_count", "block_size_per_channel",
                    "data_offset", "data_chunk_size", "data_total_size",
                    "data_payload_size", "data_blocks", "data_payload_tail"]
    rows = []
    for k in keys:
        va, vb = a.get(k), b.get(k)
        rows.append((k, va, vb, "-" if va == vb else "MISMATCH"))
    return rows


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(2)
    f = parse(sys.argv[1])
    payload = f.pop("payload")
    print(json.dumps(f, indent=2))
    if len(sys.argv) > 2:
        open(sys.argv[2], "wb").write(payload)
        print("payload written to", sys.argv[2], len(payload), "bytes")