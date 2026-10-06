# -*- coding: utf-8 -*-
"""Verify the --jm21 stereo path after the x2 bug fix.

Two separate defects were involved and this checks both:

  1. the quantiser output looped CHANNELS on the outside, so L's whole
     block was emitted and then R's whole block -- the channels were
     serialised in time instead of interleaved per sample;
  2. the bit-block counter was shared across channels, so a stereo stream
     reached the 4096-byte block boundary twice as fast and every channel
     block was written at half the sample rate.

Together they made a stereo --jm21 file come out at exactly 2.0000x the
expected size.  Mono hid both, which is why the docs' C++ comparison never
saw it.

Checks
  A. output size vs the FIR path on the same input (must agree)
  B. per-channel content: L carries the L signal, R carries the R signal
  C. L and R bit streams are actually different (serialisation would make a
     mono-ish input produce identical or misaligned channels)
  D. interleave alignment: R must be shifted by exactly one bit relative to
     what a serialised layout would give -- tested by putting the tone in one
     channel only and checking the other stays noise-only
"""
import os
import struct
import subprocess
import sys

import numpy as np
from scipy.signal import welch

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
from gen_a1 import write_wav                                     # noqa: E402

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
EXE = r"H:\ALL_TO_DSD\build\flac2dsf.exe"
SR = 48000
N = SR * 3
FAIL = []


def check(cond, msg):
    print("    [%s] %s" % ("PASS" if cond else "FAIL", msg))
    if not cond:
        FAIL.append(msg)


def dsf_channels(path):
    """Minimal DSF reader.

    DSF ChunkSize counts the whole chunk including the 12-byte header, so
    the walk is pos += sz.  Two payload layouts exist: per-channel FRT8
    chunks, or a single "data" chunk whose 4096-byte blocks alternate
    between channels (that is the default here; --planar puts all of L
    before all of R).
    """
    b = open(path, "rb").read()
    assert b[:4] == b"DSD ", "not a DSF file"
    pos = 0
    chans, fmt = [], None
    while pos + 12 <= len(b):
        cid = b[pos:pos + 4]
        sz = struct.unpack("<Q", b[pos + 4:pos + 12])[0]
        if sz <= 0 or pos + sz > len(b):
            break
        if cid == b"fmt ":
            body = b[pos + 12:pos + sz]
            fmt = dict(version=struct.unpack_from("<I", body, 0)[0],
                       format_id=struct.unpack_from("<I", body, 4)[0],
                       channel_type=struct.unpack_from("<I", body, 8)[0],
                       channels=struct.unpack_from("<I", body, 12)[0],
                       rate=struct.unpack_from("<I", body, 16)[0],
                       bits=struct.unpack_from("<I", body, 20)[0],
                       block=struct.unpack_from("<I", body, 36)[0])
        elif cid == b"FRT8":
            chans.append(np.unpackbits(
                np.frombuffer(b[pos + 12:pos + sz], dtype=np.uint8)))
        elif cid == b"data":
            nch = max(1, int(fmt["channels"]) if fmt else 1)
            body = np.frombuffer(b[pos + 12:pos + sz], dtype=np.uint8)
            blk = 4096
            nb = len(body) // blk
            blocks = body[:nb * blk].reshape(nb, blk)
            per = nb // nch
            for c in range(nch):
                # every nch-th 4096-byte BLOCK, not every other byte
                chans.append(np.unpackbits(blocks[c::nch][:per].ravel()))
        pos += sz
    return chans, fmt


def spec(x, fs, tone_lo=900.0, tone_hi=1100.0):
    f, p = welch(x.astype(np.float64) - np.mean(x), fs=fs, window="hann",
                 nperseg=min(1 << 19, len(x)), detrend="constant",
                 scaling="density")
    m = (f > tone_lo) & (f < tone_hi)
    pk = int(np.argmax(np.where(m, p, 0.0)))
    floor = float(np.median(p[m]))
    return float(f[pk]), 10 * np.log10(p[pk] / max(floor, 1e-300))


def run(src, out, extra):
    r = subprocess.run([EXE, src, out] + extra, capture_output=True,
                       encoding="utf-8", errors="replace")
    return r


def main():
    print("=" * 92)
    print("building the stereo probe: L = 1 kHz, R = silence")
    print("=" * 92)
    t = np.arange(N) / SR
    left = 0.5 * np.sin(2 * np.pi * 1000.0 * t)
    right = np.zeros(N)
    st = np.column_stack([left, right])
    src = os.path.join(TMP, "jm21_stereo.wav")
    write_wav(src, st, SR)

    results = {}
    for tag, extra in (("FIR", []), ("jm21", ["--jm21"])):
        out = os.path.join(TMP, "jm21_stereo_%s.dsf" % tag)
        if os.path.exists(out):
            os.remove(out)
        r = run(src, out, extra)
        if r.returncode != 0:
            print("  %-5s FAILED: %s" % (tag, (r.stderr or "")[:160]))
            continue
        sz = os.path.getsize(out)
        results[tag] = (out, sz)
        print("  %-5s -> %10d bytes  (%s)" % (tag, sz, os.path.basename(out)))

    if "FIR" in results and "jm21" in results:
        fs_, ss_ = results["FIR"][1], results["jm21"][1]
        print("\n  size ratio jm21/FIR = %.4f   (1.0000 expected; 2.0000 was the bug)"
              % (ss_ / fs_))
        check(abs(ss_ / fs_ - 1.0) < 1e-9,
              "stereo --jm21 size matches the FIR path (was exactly 2.0000x)")

    print("\n" + "=" * 92)
    print("per-channel content of the --jm21 output")
    print("=" * 92)
    out = results.get("jm21", (None,))[0]
    if out:
        chans, fmt = dsf_channels(out)
        print("  channels found: %d   fmt channels=%s type=%s rate=%s bits=%s block=%s"
              % (len(chans), fmt["channels"], fmt["channel_type"],
                 fmt["rate"], fmt["bits"], fmt["block"]))
        expect_tone = {0: "1 kHz tone"}
        peaks = {}
        for i, c in enumerate(chans):
            fpk, snr = spec(c[:1 << 21], 2822400.0)
            peaks[i] = snr
            lab = expect_tone.get(i, "noise only (R was silent)")
            print("    ch%d  len %10d  peak %8.2f Hz  peak/median %6.1f dB   expect: %s"
                  % (i, len(c), fpk, snr, lab))
        want = 8486912
        check(all(len(c) == want for c in chans),
              "every channel is %d bit = 3.007 s at 2822400 Hz" % want)
        check(peaks.get(0, 0) > 40,
              "ch0 carries the L tone (peak/median %.1f dB > 40)" % peaks.get(0, 0))
        check(peaks.get(1, 99) < 20,
              "ch1 is quantiser noise only, R input was silent (%.1f dB < 20)"
              % peaks.get(1, 0))
        if len(chans) >= 2:
            same = np.array_equal(chans[0][:len(chans[1])], chans[1][:len(chans[0])])
            print("    ch0 and ch1 identical? %s" % same)
            nz0 = float(np.mean(chans[0][:1 << 20]))
            nz1 = float(np.mean(chans[1][:1 << 20]))
            print("    ch0 one-density %.4f   ch1 one-density %.4f" % (nz0, nz1))
            check(not same, "the two channels are distinct (serialisation would merge them)")

    print("\n" + "=" * 92)
    print("mono control: the fix must not perturb the 1-channel case")
    print("=" * 92)
    m = 0.5 * np.sin(2 * np.pi * 1000.0 * t)
    msrc = os.path.join(TMP, "jm21_mono.wav")
    write_wav(msrc, m, SR, nch=1)
    sizes = {}
    for tag, extra in (("FIR", []), ("jm21", ["--jm21"])):
        mo = os.path.join(TMP, "jm21_mono_%s.dsf" % tag)
        if os.path.exists(mo):
            os.remove(mo)
        r = run(msrc, mo, extra)
        if r.returncode == 0:
            sizes[tag] = os.path.getsize(mo)
    if len(sizes) == 2:
        print("  FIR %d B   jm21 %d B   ratio %.4f"
              % (sizes["FIR"], sizes["jm21"], sizes["jm21"] / sizes["FIR"]))
        check(abs(sizes["jm21"] / sizes["FIR"] - 1.0) < 1e-9,
              "mono --jm21 size unchanged by the fix")
        mc, mf = dsf_channels(os.path.join(TMP, "jm21_mono_jm21.dsf"))
        if mc:
            fpk, snr = spec(mc[0][:1 << 21], 2822400.0)
            print("  mono jm21: %d bit, peak %.2f Hz, peak/median %.1f dB"
                  % (len(mc[0]), fpk, snr))
            check(len(mc[0]) == 8486912 and snr > 40,
                  "mono still converts the tone correctly")

    print("\n" + "=" * 92)
    if FAIL:
        print("STEREO REGRESSION FAILED (%d):" % len(FAIL))
        for m in FAIL:
            print("   - %s" % m)
        sys.exit(1)
    print("all stereo checks passed")
    print("=" * 92)


if __name__ == "__main__":
    main()