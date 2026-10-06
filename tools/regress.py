#!/usr/bin/env python3
"""FLAC decoder regression: flac2wav (built-in decoder) vs libFLAC (soundfile).

Bit-exact comparison of every sample. Any nonzero mismatch count is a failure.

    python tools/regress.py <dir-with-flac-files> [--keep]

Files with more than 2048 FLAC frames are what exercise the 3-byte UTF-8 frame
number encoding, which is the regression this script was added for. ffmpeg uses
a 4608-sample blocksize, so it needs >205 s of audio:

    ffmpeg -f lavfi -i "sine=frequency=997:sample_rate=48000:duration=220" \
           -f lavfi -i "anoisesrc=color=white:sample_rate=48000:duration=220:amplitude=0.05" \
           -filter_complex "[0:a][1:a]amix=inputs=2:normalize=0[a]" \
           -map "[a]" -ac 2 -c:a flac -compression_level 5 long220.flac

Both sides are read as float64, so 16/24/32-bit sources compare exactly; the
same applies to WAV, since flac2wav writes the source bit depth.
"""
import os
import struct
import subprocess
import sys
import tempfile

import numpy as np
import soundfile as sf

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEC = os.path.join(ROOT, "build", "flac2wav.exe")


def flac_blocksize(path):
    """Blocksize from the first frame header, or None.

    Encoders emit a constant blocksize, so ceil(samples / blocksize) is the
    frame count. Only used to annotate the report.
    """
    with open(path, "rb") as f:
        blob = f.read(1 << 20)
    if blob[:4] == b"ID3 ":                      # skip a leading ID3v2 tag
        size = 0
        for i in (6, 7, 8, 9):
            size = (size << 7) | (blob[i] & 0x7F)
        pos = 10 + size
    else:
        pos = blob.find(b"fLaC")
        pos = 4 if pos < 0 else pos + 4
    while pos < len(blob) - 4:
        last = blob[pos]
        ln = int.from_bytes(blob[pos + 1:pos + 4], "big")
        pos += 4 + ln
        if last & 0x80:
            break
    for i in range(pos, min(pos + 64, len(blob) - 8)):
        if blob[i] != 0xFF or (blob[i + 1] & 0xFE) != 0xF8:
            continue
        code = (blob[i + 2] >> 4) & 0xF
        if code > 7 or (blob[i + 2] & 0xF) == 0xF:
            continue
        if code == 1:
            return 192
        if 2 <= code <= 5:
            return 576 << (code - 2)
        p = i + 4
        if code == 6:
            return blob[p] + 1
        return int.from_bytes(blob[p:p + 2], "big") + 1
    return None


def compare(flac, keep, tmp):
    mine = os.path.join(tmp, "mine.wav")
    proc = subprocess.run([DEC, flac, mine], capture_output=True, text=True,
                          encoding="utf-8", errors="replace")
    if proc.returncode != 0 or not os.path.exists(mine):
        print("  %-16s DECODE FAILED: %s" % (os.path.basename(flac),
                                            (proc.stdout or proc.stderr).strip()))
        return False

    # float64 normalises both sides to +/-1.0, so a 16/24/32-bit source compares
    # exactly. (sf.read(dtype="int32") would rescale short -> 32-bit and make
    # every nonzero sample look like a mismatch.)
    a, rate_a = sf.read(mine, dtype="float64", always_2d=True)
    b, rate_b = sf.read(flac, dtype="float64", always_2d=True)
    if not keep:
        os.remove(mine)

    problems = []
    if rate_a != rate_b:
        problems.append("rate %d != %d" % (rate_a, rate_b))
    if a.shape != b.shape:
        problems.append("shape %s != %s" % (a.shape, b.shape))
    if problems:
        print("  %-16s FAIL: %s" % (os.path.basename(flac), "; ".join(problems)))
        return False

    bad = int(np.count_nonzero(a != b))
    n = a.size
    samples = a.shape[0]
    note = ""
    bs = flac_blocksize(flac)
    if bs and samples // bs > 2048:
        note = "  [%d FLAC frames > 2048: 3-byte UTF-8 frame numbers]" % (samples // bs)
    status = "ok" if bad == 0 else "FAIL"
    print("  %-16s %-4s  %d samples, %d mismatches%s"
          % (os.path.basename(flac), status, n, bad, note))
    return bad == 0


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    keep = "--keep" in sys.argv
    if not args:
        print(__doc__)
        return 2
    if not os.path.exists(DEC):
        print("missing %s - run build.bat first" % DEC)
        return 2

    files = []
    for d in args:
        files += [os.path.join(d, f) for f in sorted(os.listdir(d))
                  if f.lower().endswith(".flac")]
    if not files:
        print("no .flac files found")
        return 2

    print("comparing built-in decoder against libFLAC on %d file(s)" % len(files))
    ok = 0
    with tempfile.TemporaryDirectory() as tmp:
        for f in files:
            ok += compare(f, keep, tmp)
    print("%d/%d bit-exact" % (ok, len(files)))
    return 0 if ok == len(files) else 1


if __name__ == "__main__":
    sys.exit(main())