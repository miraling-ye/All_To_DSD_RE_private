"""Scan the single remaining unknown: g = d8.

Confirmed from two independent shapers (0x1a388 6-tap and 0x1a544 4-tap) that
the loop has NO input term other than `tbl[m]*d8`.  tbl[m] is therefore the
interpolated input sample and d8 is a plain scale factor.  `scvtf d8, w19` is a
SIGNED conversion, so g may well be negative.

Realised loop (N taps, no input term anywhere except g*x[n]):

    v[n] = sum_{i=0..N-1} A[i]*d_i[n] + g*x[n]
    u[n] = sum_{i=0..N-1} B[i]*d_i[n] + v[n] + q[n]
    d'   = [u+q, d0, ..., d_{N-2}]

Linearising the quantiser (y = q ~ v + e):

    K = 1 - B - D,  D = sum A[i] z^-(i+1) + g,  B = sum B[i] z^-(i+1)
    H   = g (1-B) / (1 - B - 2D)          signal
    NTF =     (1-B) / (1 - B - 2D)        noise
"""
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
FS = 2822400.0

# factory-default shaper 2 (0x1a544), as recorded in src/flac2dsf.cpp
A2 = [0.802319609916744, -2.100688172255984, 1.8589343651600601, -0.55437442828602768]
B2 = [3.1969667828000001, -3.8978846131775038, 2.1403520275566841, -0.44562557171397232]
# shaper 1 (0x1a388), A/B recovered this session
A1 = [0.816548258000, -3.739348271000, 6.876758658000, -6.345865412532, 2.937512250000]
B1 = [5.181249367000, -11.251843168000, 13.110028967961, -8.645326026000, 3.060285376000]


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


def gains(g, A, B, freqs):
    z = np.exp(-2j * np.pi * np.asarray(freqs, float) / FS)
    D = sum(A[i] * z ** -(i + 1) for i in range(len(A))) + g
    Bp = sum(B[i] * z ** -(i + 1) for i in range(len(B)))
    den = 1.0 - Bp - 2.0 * D
    return g * (1.0 - Bp) / den, (1.0 - Bp) / den


for label, A, B in (("shaper 2 (factory default, 4 taps)", A2, B2),
                    ("shaper 1 (recovered, 5 taps)", A1, B1)):
    print("=== %s ===" % label)
    print("   sum(A) = %+.9f   sum(B) = %.9f" % (sum(A), sum(B)))
    print("%8s %8s %9s  %s" % ("g", "H(1)", "max|s|", "SFSR dB @ -6 / -26 / -40 dBFS"))
    for g in (-2.0, -1.5, -1.0136, -1.0, -0.75, -0.5, -0.25, 0.25, 0.5, 1.0):
        H, _ = gains(g, A, B, [1.0 / FS])
        row, ok, mw = [], True, "-"
        for lvl in (0.25, 0.05, 0.01):
            x = lvl * np.sin(2 * np.pi * 1000.0 * np.arange(600000) / FS + 0.3)
            b, w = sim(x, g, A, B)
            if b is None:
                row.append("  DIVERGE")
                ok = False
            else:
                row.append("%6.1f" % sfsr(b))
        if ok:
            x = 0.25 * np.sin(2 * np.pi * 1000.0 * np.arange(600000) / FS + 0.3)
            _, w = sim(x, g, A, B)
            mw = "%.3f" % w
        print("%8.4f %8.4f %9s  %s" % (g, float(np.real(H[0])), mw, "  ".join(row)))
    print()