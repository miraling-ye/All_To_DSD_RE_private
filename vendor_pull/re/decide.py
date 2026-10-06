"""Decide the remaining unknowns by simulation.

Reading of the polyphase table (0x1a1e0/0x1a1e4): stride 16 with an interleaved
zero, so walking +8 per output sample yields coeff, 0, coeff, 0, ...

Two candidate roles for the table term `tbl[m]*d8`:
  T1  tbl holds the interpolated input, d8 = a scale g
  T2  slot5 holds the input (memset at 0x1a19c looks like it zeroes it, so this
      may be a dead coefficient) and tbl is a coefficient

Scan g for both, over input levels, reporting stability and the DC gain of the
realised loop.
"""
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
FS = 2822400.0

A5 = [0.816548258000, -3.739348271000, 6.876758658000,
      -6.345865412532, 2.937512250000]
A6 = A5 + [-0.545510875000]
B5 = [5.181249367000, -11.251843168000, 13.110028967961,
      -8.645326026000, 3.060285376000]
B6 = B5 + [-0.454489125000]


def sim(x, g, A, B, slot5_is_input, limit=6.0):
    d = [0.0] * 5
    out = np.empty(len(x), dtype=np.int8)
    worst = 0.0
    for n in range(len(x)):
        xn = x[n] if slot5_is_input else 0.0
        v = A[0] * d[0] + A[1] * d[1] + A[2] * d[2] + A[3] * d[3] + A[4] * d[4]
        if len(A) > 5:
            v += A[5] * xn
        # table term: value on every other sample (stride-16 interleave)
        if (n & 1) == 0:
            v += g * xn
        q = 1.0 if v < 0.0 else -1.0
        u = B[0] * d[0] + B[1] * d[1] + B[2] * d[2] + B[3] * d[3] + B[4] * d[4]
        if len(B) > 5:
            u += B[5] * xn
        u += v + q
        out[n] = 1 if v >= 0.0 else 0
        m = max(abs(u), abs(v))
        if m > worst:
            worst = m
        if not np.isfinite(m) or worst > limit:
            return None, worst
        d = [u, d[0], d[1], d[2], d[3]]
    return out, worst


def sfsr(bits, tone=1000.0):
    x = 2.0 * bits.astype(np.float64) - 1.0
    nfft = 1 << int(np.ceil(np.log2(len(x) * 1.25)))
    X = np.fft.rfft(x, nfft)
    X[np.fft.rfftfreq(nfft, 1.0 / FS) > 23000.0] = 0.0
    y = np.fft.irfft(X, nfft)[:len(x)]
    y = y[:len(x) // 64 * 64].reshape(-1, 64).mean(axis=1)
    w = np.hanning(len(y))
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr2 = np.fft.rfftfreq(len(y), 64.0 / FS)
    band = (fr2 >= 20) & (fr2 <= 20000)
    near = np.abs(fr2 - tone) < 30
    k = int(np.argmax(np.where(near, sp, 0)))
    return 20 * np.log10(sp[k] / max(np.sqrt((sp[band & ~near] ** 2).sum()), 1e-30))


def dc_gain(g, A, B):
    """Signal gain of the realised loop at DC (y = q, the +/-1 DAC output)."""
    D = sum(A[:5]) + (A[5] if len(A) > 5 else 0.0) + (0.5 * g)
    Bp = sum(B[:5]) + (B[5] if len(B) > 5 else 0.0)
    K = 1.0 - Bp - D
    return 0.5 * g * K / (1.0 - Bp - 2.0 * D)


for label, A, B, s5 in (("6-tap (slot5 = input)", A6, B6, True),
                        ("5-tap (slot5 dead)", A5, B5, False)):
    print("=== %s ===" % label)
    print("%7s %9s %9s  %s" % ("g", "H(1)", "max|s|", "SFSR dB @ -6 / -26 / -40 dBFS"))
    for g in (0.0, 0.25, 0.5, 1.0, 2.0, 4.0):
        row = []
        ok = True
        for lvl in (0.25, 0.05, 0.01):
            x = lvl * np.sin(2 * np.pi * 1000.0 * np.arange(600000) / FS + 0.3)
            b, w = sim(x, g, A, B, s5)
            if b is None:
                row.append("  DIVERGE")
                ok = False
            else:
                row.append("%6.1f" % sfsr(b))
        mw = "-"
        if ok:
            x = 0.25 * np.sin(2 * np.pi * 1000.0 * np.arange(600000) / FS + 0.3)
            _, w = sim(x, g, A, B, s5)
            mw = "%.3f" % w
        print("%7.2f %9.4f %9s  %s" % (g, dc_gain(g, A, B), mw, "  ".join(row)))
    print()