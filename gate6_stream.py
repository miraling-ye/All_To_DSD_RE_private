#!/usr/bin/env python3
"""
GATE 6 -- streaming DSD core vs the batch converter.

The streaming core (--stream-out) is only useful if it produces the same DSF
as convertFile(); "looks equivalent" is not good enough, because every past
structural defect in this project (bit reversal, block layout, sample-count
scale) produced output that was byte-plausible and audibly wrong.

So this gate asserts:

  1. batch DSF == streaming DSF, byte for byte, for every mode/path pair
  2. streaming output does not depend on the push() chunk size -- including
     chunk sizes that are not divisors of the 4096-frame DSP block, which is
     where a boundary bug would show
  3. the DSF header fields agree with the payload (rate, sample count, sizes),
     since the streaming writer emits the header up front and patches it at
     finish, and a wrong patch yields a file that silently will not play

Run:  python gate6_stream.py
"""
import os
import struct
import subprocess
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
EXE = os.path.join(ROOT, "build", "flac2dsf.exe")
TMP = os.path.join(ROOT, "gate6")

CASES = [
    # (label, wav, extra args)
    ("jm21 DSD256", "src44.wav", ["-r", "256", "--jm21", "--force-dsf"]),
    ("jm21 DSD256 @48k", "src48.wav", ["-r", "256", "--jm21", "--force-dsf"]),
    ("jm21 DSD512", "src44.wav", ["-r", "512", "--jm21", "--force-dsf"]),
    ("jm21 mode2 DSD256", "src44.wav", ["-r", "256", "--jm21", "--jm21-mode", "2", "--force-dsf"]),
    ("FIR DSD256", "src44.wav", ["-r", "256", "--force-dsf"]),
    ("FIR DSD512", "src44.wav", ["-r", "512", "--force-dsf"]),
    # 48 kHz is the DECIMATING direction for the FIR path (48000 -> 44100 via
    # planRate), so it is the only case that exercises StreamingDecimator's
    # end-of-signal clamp in finish().  A 48 kHz FIR case was missing here, and
    # the bug it would have caught lived exactly there.
    ("FIR DSD256 @48k", "src48.wav", ["-r", "256", "--force-dsf"]),
    ("FIR DSD512 @48k", "src48.wav", ["-r", "512", "--force-dsf"]),
]

# deliberately awkward: 1, 3, 999 and 5000 frame pushes straddle the 4096
# block, the 1024 DSF block and the 48-tap resampler history in different phases
CHUNKS = [1, 3, 999, 1024, 4096, 5000]


def run(args, **kw):
    return subprocess.run([EXE] + args, capture_output=True, text=True, **kw)


def raw_from_wav(path, bits, rate):
    """strip the WAV header so --stream-out reads exactly the samples the
    batch path decodes, in the same order"""
    out = os.path.join(TMP, os.path.basename(path) + ".s%d" % bits)
    with open(path, "rb") as f:
        data = f.read()
    assert data[0:4] == b"RIFF"
    pos, fmt, ch = 12, None, None
    while pos + 8 <= len(data):
        cid = data[pos:pos + 4]
        csz = struct.unpack("<I", data[pos + 4:pos + 8])[0]
        if cid == b"fmt ":
            fmt = struct.unpack("<HHIIHH", data[pos + 8:pos + 24])
        if cid == b"data":
            payload = data[pos + 8:pos + 8 + csz]
            break
        pos += 8 + csz + (csz & 1)
    # ffmpeg writes WAVE_FORMAT_EXTENSIBLE (0xFFFE) for 24-bit; the payload is
    # still plain packed 24-bit LSB-first, which is what --pcm-bits 24 reads.
    assert fmt[0] in (1, 0xFFFE), fmt
    assert fmt[5] == bits, fmt
    with open(out, "wb") as f:
        f.write(payload)
    return out, fmt[1], fmt[2]


def dsf_header(path):
    with open(path, "rb") as f:
        h = f.read(92)
    assert h[0:4] == b"DSD ", h[0:4]
    total, meta = struct.unpack("<QQ", h[12:28])
    ver, fmtid, ctype, ch, rate, bits = struct.unpack("<IIIIII", h[40:64])
    samples, = struct.unpack("<Q", h[64:72])
    blk, = struct.unpack("<I", h[72:76])
    dsz, = struct.unpack("<Q", h[84:92])
    size = os.path.getsize(path)
    return dict(total=total, meta=meta, ch=ch, rate=rate, bits=bits,
                samples=samples, blk=blk, dsz=dsz, size=size)


def main():
    if not os.path.exists(EXE):
        print("build/flac2dsf.exe missing -- run build_gate.py first")
        return 1
    os.makedirs(TMP, exist_ok=True)
    fails = []

    for label, wav, extra in CASES:
        wavp = os.path.join(TMP, wav)
        if not os.path.exists(wavp):
            print(f"  {label}: missing {wavp}")
            return 1

        batch = os.path.join(TMP, "batch.dsf")
        r = run(extra + [wavp, batch, "-q"])
        if r.returncode != 0:
            fails.append(f"{label}: batch failed: {r.stderr.strip()}")
            print(f"  {label:22s} BATCH FAIL")
            continue

        with open(wavp, "rb") as f:
            hdr = f.read(44)
        bits = struct.unpack("<H", hdr[34:36])[0]
        rate = struct.unpack("<I", hdr[24:28])[0]
        ch = struct.unpack("<H", hdr[22:24])[0]
        rawp, _, _ = raw_from_wav(wavp, bits, rate)

        ref = open(batch, "rb").read()
        row = []
        ok_all = True
        for ck in CHUNKS:
            out = os.path.join(TMP, "stream.dsf")
            if os.path.exists(out):
                os.remove(out)
            r = run(["--stream-out", out, "--stream-out-chunk", str(ck),
                     "--pcm-bits", str(bits), "--pcm-channels", str(ch),
                     "--pcm-rate", str(rate)] + extra + ["-q", rawp])
            if r.returncode != 0:
                fails.append(f"{label} chunk={ck}: exit {r.returncode}: {r.stderr.strip()}")
                ok_all = False
                row.append(f"{ck}:ERR")
                continue
            got = open(out, "rb").read()
            same = (got == ref)
            if not same:
                ok_all = False
                first = next(i for i in range(min(len(got), len(ref))) if got[i] != ref[i])
                fails.append(f"{label} chunk={ck}: {len(got)} vs {len(ref)} bytes, "
                             f"first diff at {first}")
                row.append(f"{ck}:DIFF@{first}")
            else:
                row.append(f"{ck}:ok")

        # header self-consistency.  The sample count is 1-bit samples per
        # channel and the final block is zero-padded, so it is NOT required to
        # be a multiple of the block size; the real invariant is that the
        # payload is exactly ceil(samples/32768) blocks per channel.
        h = dsf_header(batch)
        prob = []
        if h["total"] != h["size"]:
            prob.append(f"total {h['total']} != size {h['size']}")
        if h["dsz"] != h["size"] - 80:
            prob.append(f"data chunk size {h['dsz']} != payload {h['size']-80}")
        per_ch = -(-h["samples"] // 32768)          # ceil
        if h["size"] - 92 != per_ch * 4096 * h["ch"]:      # payload starts at 92
            prob.append(f"payload {h['size']-92} != {per_ch} blocks x {h['ch']} ch")
        exp_rate = 2822400 * (2 ** {64: 0, 128: 1, 256: 2, 512: 3}[int(extra[extra.index('-r') + 1])])
        if h["rate"] != exp_rate:
            prob.append(f"rate {h['rate']} != expected {exp_rate}")
        if prob:
            fails.append(f"{label}: header " + "; ".join(prob))
            ok_all = False

        print(f"  {label:22s} {h['rate']:>9} Hz  {h['samples']:>12} smp/ch  "
              f"{h['size']/1e6:7.1f} MB   {'PASS' if ok_all else 'FAIL'}   "
              + " ".join(row))

    print()
    if fails:
        print("GATE 6 FAIL")
        for f in fails:
            print("   -", f)
        return 1
    print("GATE 6 (streaming DSF == batch DSF, chunk-size independent): PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())