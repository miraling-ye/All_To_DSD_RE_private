"""tbl[] is the PCM, not coefficients -- settle the loop.

Newly closed from the prologue:
    [x29-0x60] = handle + 0x3a0   (channel 0 PCM, doubles)
    [x29-0x58] = handle + 0x103a0 (channel 1 PCM, doubles)
    0x1a184  ldr x1, [x29-0x60 + 8*channel]
    0x1a19c  bl memcpy            =>  memcpy(handle+0xa3a0, handle+0x3a0, 8*(n>>1))

so handle+0xa3a0 holds this block's PCM, handle+0x203a0 holds the stride-16
expansion built from it, and the quantiser's `ldr d7,[x8]` reads PCM-derived
values.  The signal path IS tbl[m]*g; only g was wrong (g = 16 - arg6, not 48).

Shaper 1 state: slots 0..4 shift, slot 5 is static (copied once).  A/B over the
five live taps; a5/b5 only matter through the static slot5 value.
"""
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
FS = 2822400.0

A = [0.816548258000, -3.739348271000, 6.876758658000, -6.345865412532, 2.937512250000]
B = [5.181249367000, -11.251843168000, 13.110028967961, -8.645326026000, 3.060285376000]
A5 = -0.545510875000
B5 = -0.454489125000


def sim(x, g, slot5, interleave, limit=6.0):
    """interleave: 1 = every sample carries signal, 2 = every other (stride-16 zero fill)."""
    d = [0.0] * 5
    out = np.empty(len(x), dtype=np.int8)
    worst = 0.0
    for n in range(len(x)):
        tbl = x[n] if (n % interleave) == 0 else 0.0
        v = g * tbl + slot5 * A5
        u = slot5 * B5
        for k in range(5):
            v += A[k] * d[k]
            u += B[k] * d[k]
        q = 1.0 if v < 0.0 else -1.0
        u += v + q
        out[n] = 1 if v >= 0.0 else 0
        m = abs(u) if abs(u) > abs(v) else abs(v)
        if m > worst:
            worst = m
        if not np.isfinite(m) or worst > limit:
            return None, worst
        d = [u] + d[:4]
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


def dc_gain(g, slot5):
    D = sum(A) + g + A5 * slot5
    Bp = sum(B) + B5 * slot5
    K = 1.0 - Bp - D
    # y ~ v + e ; y = g*tbl-driven loop -> signal gain from input through g
    return g / (1.0 - Bp - 2.0 * D) if K != 0 else float('nan')


print("g = 16 - arg6, arg6 in 0..16 ; slot5 = 0 ; both interleave modes")
print("%5s %6s %8s %8s  %s" % ("arg6", "g", "H", "max|s|", "SFSR @ -6/-26/-40 dBFS"))
for arg6 in range(0, 17):
    g = 16.0 - arg6
    for il in (1, 2):
        row, ok, mw = [], True, "-"
        for lvl in (0.25, 0.05, 0.01):
            x = lvl * np.sin(2 * np.pi * 1000.0 * np.arange(400000) / FS + 0.3)
            b, w = sim(x, g, 0.0, il)
            if b is None:
                row.append("  DIVERGE")
                ok = False
            else:
                row.append("%6.1f" % sfsr(b))
        if ok:
            x = 0.25 * np.sin(2 * np.pi * 1000.0 * np.arange(400000) / FS + 0.3)
            _, w = sim(x, g, 0.0, il)
            mw = "%.3f" % w
        print("%5d %6.1f %8.4f %8s  %s   interleave=%d"
              % (arg6, g, dc_gain(g, 0.0), mw, "  ".join(row), il))