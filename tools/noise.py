#!/usr/bin/env python3
"""Independent DSD quality measurement: box-filter a DSF and measure the tone
against the in-band noise floor.

    python tools/noise.py <file.dsf> [--tone HZ] [--band 20 20000]

This deliberately shares no code with the converter: it re-reads the container
from the Sony DSF spec offsets, unpacks the DSD bitstream LSB-first, low-passes
it with a plain box filter (which is what a DSD DAC's first stage does) and then
does an FFT. SFSR = tone amplitude vs in-band noise RMS.
"""
import argparse
import os
import struct
import sys

import numpy as np


def read_dsd(path, max_blocks=None):
    with open(path, "rb") as f:
        blob = f.read()
    if blob[:4] != b"DSD ":
        raise SystemExit("not a DSF file")
    if struct.unpack("<Q", blob[4:12])[0] != 28:
        raise SystemExit("bad DSD chunk size")
    if blob[28:32] != b"fmt ":
        raise SystemExit("bad fmt chunk")
    if struct.unpack("<Q", blob[32:40])[0] != 52:
        raise SystemExit("bad fmt chunk size")
    ch_type, ch, rate, bps = struct.unpack("<IIII", blob[48:64])
    samples = struct.unpack("<Q", blob[64:72])[0]
    block = struct.unpack("<I", blob[72:76])[0]
    data_size = struct.unpack("<Q", blob[84:92])[0]
    if blob[80:84] != b"data":
        raise SystemExit("bad data chunk")
    payload = data_size - 12
    off = 92
    blocks = payload // (block * ch)
    if max_blocks:
        blocks = min(blocks, max_blocks)
    n = blocks * block
    raw = np.frombuffer(blob[off:off + n * ch], dtype=np.uint8).reshape(blocks, ch, block)
    bits = np.unpackbits(raw, axis=2, bitorder="little")
    return {"ch_type": ch_type, "ch": ch, "rate": rate, "bps": bps,
            "samples": samples, "block": block, "file_size": len(blob),
            "declared_data": data_size - 12, "bits": bits}


def analyse(x, rate, tone, lo, hi, drop=0.25):
    """x: 1-D float DSD bitstream (+-1). Returns SFSR and friends."""
    x = 2.0 * x - 1.0
    n = len(x)
    a = int(n * drop)
    seg = x[a:n - a] if n - 2 * a > 4096 else x
    n = len(seg)

    # Brick-wall low-pass at the audio band first. A plain box filter would fold
    # the (deliberately huge) high-frequency shaped noise straight back into the
    # measurement band and under-report SFSR by ~20 dB.
    nfft = 1 << int(np.ceil(np.log2(n * 1.25)))
    X = np.fft.rfft(seg, nfft)
    X[np.fft.rfftfreq(nfft, 1.0 / rate) > hi * 1.15] = 0.0
    seg = np.fft.irfft(X, nfft)[:n]

    g = 64
    m = (len(seg) // g) * g
    y = seg[:m].reshape(-1, g).mean(axis=1)
    ny = len(y)
    fr = np.fft.rfftfreq(ny, g / rate)
    win = np.hanning(ny)
    sp = np.abs(np.fft.rfft(y * win))
    sp *= 2.0 / (win.sum())

    band = (fr >= lo) & (fr <= hi)
    if tone:
        near = np.abs(fr - tone) < max(30.0, tone * 0.02)
        k = int(np.argmax(np.where(near, sp, 0.0)))
        amp = sp[k]
        noise = np.sqrt((sp[band & ~near] ** 2).sum())
    else:
        k = int(np.argmax(np.where(band, sp, 0.0)))
        amp = sp[k]
        near = np.abs(fr - fr[k]) < max(30.0, fr[k] * 0.02)
        noise = np.sqrt((sp[band & ~near] ** 2).sum())
    sfsr = 20 * math_log10(amp / noise) if noise > 0 else float("inf")
    spurs = sp[band & ~near]
    return {"tone_hz": fr[k], "amp": amp, "noise": noise, "sfsr": sfsr,
            "dc": sp[0], "max_spur": float(spurs.max()) if spurs.size else 0.0,
            "out_rate": rate / g, "recon_len": m}


def math_log10(x):
    import math
    return math.log10(x)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dsf")
    ap.add_argument("--tone", type=float, default=None, help="expected tone, Hz")
    ap.add_argument("--band", type=float, nargs=2, default=(20.0, 20000.0))
    ap.add_argument("--blocks", type=int, default=400, help="max blocks per channel")
    a = ap.parse_args()

    d = read_dsd(a.dsf, a.blocks)
    print("%s: %d ch, %d Hz, sample_count=%d, block=%d, declared=%d, file=%d, ch_type=%d"
          % (os.path.basename(a.dsf), d["ch"], d["rate"], d["samples"], d["block"],
             d["declared_data"], d["file_size"], d["ch_type"]))
    for c in range(d["ch"]):
        r = analyse(d["bits"][:, c, :].reshape(-1), d["rate"], a.tone, *a.band)
        print("  ch%d  SFSR %6.1f dB   tone %.1f Hz amp %.4f   in-band noise %.6f"
              "   DC %.5f   worst spur %.5f"
              % (c, r["sfsr"], r["tone_hz"], r["amp"], r["noise"], r["dc"], r["max_spur"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())