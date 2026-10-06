"""Sweep the input scale into the quantiser.

The device's PCM arrives 24-bit left-justified (x256) and the interpolator has a
measured DC gain of 1/32, so a full-scale signal reaches the quantiser as
tbl = +-8 and v = tbl*d8 = +-96.  My C++ normalises PCM to +-1, which made the
drive 0.375 -- below the +-1 quantiser step, so the limit cycle swamped the
signal.  Find the scale that actually maximises SFSR.
"""
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import final_interp
from quant6 import A, B, fma

FS = 2822400.0
SYSR = 176400.0
TONE = 1000.0


def quantize(buf, d8=12.0, cap=None, guard=1e9):
    s = [0.0] * 6
    bits = []
    m = len(buf) if cap is None else min(cap, len(buf))
    for i in range(m):
        v = s[0] * A[0]
        for k in range(1, 6):
            v = fma(s[k], A[k], v)
        v = fma(buf[i], d8, v)
        u = s[0] * B[0]
        for k in range(1, 6):
            u = fma(s[k], B[k], u)
        bit = 1 if v >= 0.0 else 0
        new = (u + v) + (1.0 if v < 0.0 else -1.0)
        s = [new] + s[:5]
        bits.append(bit)
        if not (abs(new) < guard):
            return bits, float("inf")
    return bits, max(abs(x) for x in s)


def sfsr(bits, tone=TONE, sr=SYSR):
    x = 2.0 * np.asarray(bits, dtype=np.float64) - 1.0
    k = np.ones(16) / 16.0
    y = np.convolve(x, k, mode="same")[::16]
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / sr)
    band = (fr >= 20) & (fr <= 20000)
    near = np.abs(fr - tone) < 25
    i = int(np.argmax(np.where(near, sp, 0.0)))
    t = float(sp[i])
    r = float(np.sqrt((sp[band & ~near] ** 2).sum()))
    return t, r, (20 * np.log10(t / r) if r > 0 else float("inf"))


if __name__ == "__main__":
    nfr = 8192
    t = np.arange(nfr) / SYSR
    base = final_interp.interpolate(list(0.5 * np.sin(2 * np.pi * TONE * t)))
    peak0 = max(abs(x) for x in base)
    print("interpolated peak for a 0.5 input = %.5g" % peak0)
    print("%10s %9s %12s %11s %11s %9s"
          % ("x scale", "v drive", "max|state|", "tone", "in-band", "SFSR"))
    for sc in (1, 8, 32, 64, 128, 180, 256, 300, 512):
        buf = [x * sc for x in base]
        bits, mq = quantize(buf, d8=12.0, cap=65536)
        if not np.isfinite(mq):
            print("%10d %9.3g %12s %11s %11s %9s" % (sc, peak0 * sc * 12, "inf", "-", "-", "-"))
            continue
        tt, rr, ss = sfsr(bits)
        print("%10d %9.4g %12.4g %11.5f %11.3e %9.1f"
              % (sc, peak0 * sc * 12, mq, tt, rr, ss))