#!/usr/bin/env python3
"""Low-level / silence behaviour test for the DSF converter.

Generates a 1 kHz tone at a ladder of levels plus TRUE digital silence,
converts each with the default (FIR) path, then measures the 1-bit stream:

  bit density   fraction of 1 bits; 0.5 for a balanced stream
  recovered     level recovered after box-filter + decimate, vs the input
  in-band RMS   residual noise after notching the tone (20-20 kHz)
  peak          strongest non-tone partial: catches self-oscillation and spurs

For TRUE SILENCE there is no tone, so the important number is `peak`: a good
modulator must emit a near-constant stream with no audible partial. A strong
peak means self-oscillation.

    python tools/lowlevel_test.py [--out DIR] [--exe PATH] [--keep]
"""
import argparse
import os
import struct
import subprocess
import sys
import wave

import numpy as np

DSF_RATE = 2822400
L = 64
SR = 44100
TONE = 1000.0
SECONDS = 6.0


# ---------------------------------------------------------------- test signal
def write_wav(path, samples):
    """samples: float array in +-1, written as 16-bit PCM."""
    pcm = np.clip(np.rint(samples * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def gen(peak):
    n = int(SR * SECONDS)
    t = np.arange(n) / SR
    if peak == 0.0:
        return np.zeros(n)
    return peak * np.sin(2 * np.pi * TONE * t)


# ---------------------------------------------------------------- DSF reading
def read_dsd(path):
    d = open(path, "rb").read()
    assert d[:4] == b"DSD ", "not a DSF"
    assert struct.unpack("<Q", d[4:12])[0] == 28, "bad DSD chunk size"
    assert d[28:32] == b"fmt ", "bad fmt chunk"
    ch = struct.unpack("<I", d[52:56])[0]
    rate = struct.unpack("<I", d[56:60])[0]
    samples = struct.unpack("<Q", d[64:72])[0]
    blk = struct.unpack("<I", d[72:76])[0]
    # per the Sony DSF spec a chunk's size field includes its own 8-byte
    # header, so the fmt chunk spans 28..80 and 'data' sits at 80
    off = 80
    assert d[off:off + 4] == b"data", "no data chunk at 80 (got %r)" % d[off:off + 4]
    dsize = struct.unpack("<Q", d[off + 4:off + 12])[0]
    payload = d[off + 12:]
    # `samples` is BITS per channel; a blk-byte block holds blk*8 bits
    nframes = -(-samples // (blk * 8))
    need = nframes * ch * blk
    assert dsize - 12 >= need, "data chunk size %d < %d" % (dsize - 12, need)
    raw = payload[:need]
    a = np.frombuffer(raw, dtype=np.uint8).reshape(-1, blk)
    bits = np.unpackbits(a, axis=1, bitorder="little")[:, :blk * 8]
    bits = bits.reshape(ch, -1)
    return bits[:, :samples], rate, ch


def recover(bits, rate, ch):
    """Box-filter (a DSD DAC's first stage) then decimate by L."""
    n = bits[0].size
    x = bits.astype(np.float64).mean(axis=0) * 2.0 - 1.0   # +-1
    k = np.ones(rate // SR) / (rate // SR)                  # box filter
    y = np.convolve(x, k, mode="same")
    y = y[::rate // SR]
    return y[:max(1, n // (rate // SR))]


# ---------------------------------------------------------------- measurement
def measure(bits, rate, ch, level_db, seconds=SECONDS):
    y = recover(bits, rate, ch)
    n = y.size
    dens = float(bits.mean())
    if level_db is None:                       # silence: no tone to notch
        tone = None
        win = np.hanning(n)
        sp = np.abs(np.fft.rfft(y * win)) * 2.0 / win.sum()
        fr = np.fft.rfftfreq(n, 1.0 / SR)
        band = (fr >= 20) & (fr <= 20000)
        pk = float(sp[band].max()) if band.any() else 0.0
        pkf = float(fr[band][np.argmax(sp[band])]) if band.any() else 0.0
        return dict(dens=dens, recovered=0.0, inband=pk, peak=pk, peakf=pkf)

    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / SR)
    band = (fr >= 20) & (fr <= 20000)
    near = np.abs(fr - TONE) < 30
    k = int(np.argmax(np.where(near, sp, 0.0)))
    tone = float(sp[k])
    resid = float(np.sqrt((sp[band & ~near] ** 2).sum()))
    pk = float(sp[band & ~near].max())
    pkf = float(fr[band & ~near][np.argmax(sp[band & ~near])])
    return dict(dens=dens, recovered=tone, inband=resid, peak=pk, peakf=pkf)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(os.environ.get("TEMP", "."),
                                                  "lowlevel"))
    ap.add_argument("--exe", default="build/flac2dsf.exe")
    ap.add_argument("--keep", action="store_true")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)

    levels = [None, -120, -100, -80, -60, -40, -20]
    print("%9s %7s %11s %11s %11s %9s"
          % ("input", "bitden", "recovered", "in-band", "peak", "peak Hz"))
    print("-" * 66)
    rows = []
    for lv in levels:
        peak = 0.0 if lv is None else 10.0 ** (lv / 20.0)
        tag = "silence" if lv is None else "%+ddBFS" % lv
        wav = os.path.join(a.out, "in_%s.wav" % tag.replace("+", "").replace("-", "m"))
        dsf = wav[:-4] + ".dsf"
        write_wav(wav, gen(peak))
        r = subprocess.run([a.exe, wav, dsf, "-r", "64", "-q"],
                           capture_output=True, text=True)
        if r.returncode != 0:
            print("%9s  CONVERT FAILED: %s" % (tag, r.stderr.strip()[:40]))
            continue
        bits, rate, ch = read_dsd(dsf)
        m = measure(bits, rate, ch, lv)
        exp = 0.0 if lv is None else 10.0 ** (lv / 20.0)
        got = m["recovered"]
        err = "     -    " if exp == 0 else "%+6.1f dB" % (20 * np.log10(got / exp))
        print("%9s %7.4f %7.3f(%s) %11.3e %11.3e %9.1f"
              % (tag, m["dens"], got, err, m["inband"], m["peak"], m["peakf"]))
        rows.append((tag, m))
        if not a.keep:
            for f in (wav, dsf):
                if os.path.exists(f):
                    os.remove(f)

    print()
    sil = [m for t, m in rows if t == "silence"]
    if sil:
        s = sil[0]
        verdict = ("OK - no audible partial (%.2e)" % s["peak"] if s["peak"] < 1e-3
                   else "SELF-OSCILLATION (%.2e @ %.0f Hz)" % (s["peak"], s["peakf"]))
        print("silence: bit density %.4f, strongest partial %.3e @ %.0f Hz -> %s"
              % (s["dens"], s["peak"], s["peakf"], verdict))


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    main()