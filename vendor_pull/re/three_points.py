"""The three traced points, plus a wide scan including g = w19 = 48.

Point 1: the biquad does NOT touch the quantiser state.
  Its six state doubles are at handle + 48*x8 + 0x210 .. 0x238 (0x1a220-0x1a24c),
  its input is [handle + x23 - 0x80000] (0x1a250-0x1a254), and it stores only
  inside that 0x210..0x238 window.  The quantiser state is handle + x24
  (0x1a108: add x22, x25, x24).  Different ranges.

Point 2: slot 5 is never written.
  0x1a14c is the per-channel loop head (add x28,#1 / cmp #2 / b.eq).  The reseed
  stores slots 0..4 only (0x1a16c..0x1a198) and then calls 0x1e040 with the
  per-channel pointer, which clears the rest.  Inside the quantiser, slot 5 is
  re-read and written straight back (0x1a414/0x1a41c).  So slot5 == 0 and the
  6th tap (a5, b5) is dead for shaper 1.

Point 3: x20 == x0, the caller's per-channel pointer array, and
  x20[ch] is what the quantiser loads (ldr x10, [x20, x28, lsl #3]).  The struct
  written at 0x1a16c is handle + x24 with no channel offset.

Consequence: the loop is 5 taps (A sums to 0.545605482, B to 1.454394517) and
the ONLY signal path is tbl[m]*d8.
"""
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
FS = 2822400.0

A1 = [0.816548258000, -3.739348271000, 6.876758658000, -6.345865412532, 2.937512250000]
B1 = [5.181249367000, -11.251843168000, 13.110028967961, -8.645326026000, 3.060285376000]
A2 = [0.802319609916744, -2.100688172255984, 1.8589343651600601, -0.55437442828602768]
B2 = [3.1969667828000001, -3.8978846131775038, 2.1403520275566841, -0.44562557171397232]


def sim(x, g, A, B, limit=4.0):
    n = len(A)
    d = [0.0] * n
    out = np.empty(len(x), dtype=np.int8)
    worst = 0.0
    for i in range(len(x)):
        v = g * x[i]
        u = 0.0
        for k in range(n):
            v += A[k] * d[k]
            u += B[k] * d[k]
        q = 1.0 if v < 0.0 else -1.0
        u += v + q
        out[i] = 1 if v >= 0.0 else 0
        m = abs(u) if abs(u) > abs(v) else abs(v)
        if m > worst:
            worst = m
        if not np.isfinite(m) or worst > limit:
            return None, worst
        d = [u] + d[:n - 1]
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


def h1(g, A, B):
    z = 1.0 + 0j
    D = sum(A) + g
    Bp = sum(B)
    den = 1.0 - Bp - 2.0 * D
    return (g * (1.0 - Bp) / den, (1.0 - Bp) / den)


for label, A, B in (("shaper 1, 5 taps (slot5 dead)", A1, B1),
                    ("shaper 2, 4 taps (factory)", A2, B2)):
    print("=== %s ===   sum(A)=%.9f  sum(B)=%.9f" % (label, sum(A), sum(B)))
    print("%10s %11s %11s %9s  %s" % ("g", "H(1)", "NTF(1) dB", "max|s|", "SFSR @ -6/-26/-40 dBFS"))
    for g in (-48.0, -12.0, -6.0, -2.0, -1.0, -0.5, 0.5, 1.0, 2.0, 6.0, 12.0, 48.0, 96.0, 192.0):
        H, N = h1(g, A, B)
        row, ok, mw = [], True, "-"
        for lvl in (0.25, 0.05, 0.01):
            x = lvl * np.sin(2 * np.pi * 1000.0 * np.arange(400000) / FS + 0.3)
            b, w = sim(x, g, A, B)
            if b is None:
                row.append("  DIVERGE")
                ok = False
            else:
                row.append("%6.1f" % sfsr(b))
        if ok:
            x = 0.25 * np.sin(2 * np.pi * 1000.0 * np.arange(400000) / FS + 0.3)
            _, w = sim(x, g, A, B)
            mw = "%.3f" % w
        print("%10.2f %11.5f %11.2f %9s  %s"
              % (g, float(np.real(H)), float(20 * np.log10(abs(N))), mw, "  ".join(row)))
    print()