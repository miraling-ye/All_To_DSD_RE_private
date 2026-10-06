"""Fine sweep of the narrow stable window for shaper==2 (4 taps, factory default).

Coarse sweep: scale 2 bounded (|s|=8.8), scale 4 diverged.  If a usable operating
point exists it must live between them.
"""
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import final_interp
from shaper2 import run

SYSR = 176400.0


def fma(a, b, c):
    return float(FR(a) * FR(b) + FR(c))


def quant(buf, A, B, d8=12.0, cap=131072, guard=1e12):
    s = [0.0] * 4
    bits = []
    for i in range(min(cap, len(buf))):
        v = s[0] * A[0]
        for k in range(1, 4):
            v = fma(s[k], A[k], v)
        v = fma(buf[i], d8, v)
        u = s[0] * B[0]
        for k in range(1, 4):
            u = fma(s[k], B[k], u)
        new = (u + v) + (1.0 if v < 0 else -1.0)
        s = [new] + s[:3]
        bits.append(1 if v >= 0 else 0)
        if not (abs(new) < guard):
            return bits, float("inf"), i
    return bits, max(abs(x) for x in s), min(cap, len(buf))


def sfsr(bits, sr=SYSR, tone=1000.0):
    x = 2.0 * np.asarray(bits, dtype=np.float64) - 1.0
    y = np.convolve(x, np.ones(16) / 16.0, mode="same")[::16]
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / sr)
    band = (fr >= 20) & (fr <= 20000)
    near = np.abs(fr - tone) < 25
    i = int(np.argmax(np.where(near, sp, 0.0)))
    t, r = float(sp[i]), float(np.sqrt((sp[band & ~near] ** 2).sum()))
    return t, r, (20 * np.log10(t / r) if r > 0 else float("inf"))


if __name__ == "__main__":
    coef, _rows = run(frames=8)
    A = [coef["A%d" % i] for i in range(4)]
    B = [coef["B%d" % i] for i in range(4)]
    nfr = 16384
    t = np.arange(nfr) / SYSR
    base = final_interp.interpolate(list(0.5 * np.sin(2 * np.pi * 1000.0 * t)))
    pk = max(abs(x) for x in base)
    print("interpolated peak (0.5 input) = %.5g ; d8=12" % pk)
    print("%9s %9s %12s %10s %11s %8s %8s"
          % ("scale", "v drive", "max|state|", "tone", "in-band", "SFSR", "blow@"))
    for sc in (1.0, 1.5, 2.0, 2.25, 2.5, 2.75, 3.0, 3.25, 3.5, 3.75, 4.0):
        bits, mq, n = quant([x * sc for x in base], A, B)
        if not np.isfinite(mq):
            print("%9.2f %9.4g %12s %10s %11s %8s %8d"
                  % (sc, pk * sc * 12, "inf", "-", "-", "-", n))
            continue
        tt, rr, ss = sfsr(bits)
        print("%9.2f %9.4g %12.4g %10.5f %11.3e %8.1f %8d"
              % (sc, pk * sc * 12, mq, tt, rr, ss, n))