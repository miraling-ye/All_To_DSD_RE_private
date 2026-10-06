"""Simulate the shaper-1 loop exactly as disassembled at 0x1a388.

Register trace of the inner loop (x10 = state, s5 reloaded from [x10+0x20] and
written straight back to [x10+0x28], so slot 5 is NOT part of the shift register):

    d0..d4 = x10[0..4]      slot5 = x10[5]

    v  = a0*d0 + a1*d1 + a2*d2 + a3*d3 + a4*d4 + a5*slot5 + tbl[m]*d8
    u  = b0*d0 + b1*d1 + b2*d2 + b3*d3 + b4*d4 + b5*slot5 + v + q
    bit = (v >= 0)                       cset w11, ge
    q   = (v < 0) ? +1 : -1              fcsel d1, d26(+1), d24(-1), lt

    x10[0] = u + q
    x10[1..4] = old x10[0..3]
    x10[5]   = unchanged            <- input sample, written by the polyphase stage

Coefficients read from .rodata (adrp page base + immediate offset):
    A = [d25, d27, d28, 0x8010, 0x7f58, 0x7ec0]
    B = [0x7e50, 0x7ff8, 0x8018, 0x7fb8, 0x7e58, 0x7e80]

There is no algebraic loop: every term uses the state as it was before the
update, exactly as in the firmware.
"""
import struct
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
FS = 2822400.0

A = [0.816548258000, -3.739348271000, 6.876758658000,
     -6.345865412532, 2.937512250000, -0.545510875000]
B = [5.181249367000, -11.251843168000, 13.110028967961,
     -8.645326026000, 3.060285376000, -0.454489125000]


def sim(x, w=None, limit=16.0):
    """x: input samples.  w: per-sample time-varying term tbl[m]*d8 (None -> 0)."""
    d = [0.0] * 5
    out = np.empty(len(x), dtype=np.int8)
    worst = 0.0
    for n in range(len(x)):
        xn = x[n]
        v = A[0] * d[0] + A[1] * d[1] + A[2] * d[2] + A[3] * d[3] + A[4] * d[4] + A[5] * xn
        if w is not None:
            v += w[n]
        q = 1.0 if v < 0.0 else -1.0
        u = B[0] * d[0] + B[1] * d[1] + B[2] * d[2] + B[3] * d[3] + B[4] * d[4] + B[5] * xn + v + q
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


print("simulated with the recovered coefficients, w = 0")
print("%9s  %-10s %s" % ("level", "max|s|", "SFSR dB"))
for lvl in (0.5, 0.25, 0.05, 0.01, 0.001):
    x = lvl * np.sin(2 * np.pi * 1000.0 * np.arange(2_000_000) / FS + 0.3)
    b, wmax = sim(x)
    if b is None:
        print("%9.4g  %10.3g  DIVERGES" % (lvl, wmax))
    else:
        print("%9.4g  %10.4f  %6.1f" % (lvl, wmax, sfsr(b)))

# linearised loop analysis
z = np.exp(-2j * np.pi * np.array([20, 100, 1000, 5000, 10000, 20000]) / FS)
d = np.zeros(5)
for i in range(5):
    d[i] = sum(A[k] * z ** -(k - i) for k in range(5)) + A[5]
u = sum(B[k] * z ** -(k - i) for k in range(5)) + B[5]
v_over_u = d / (1.0 - u)
ntf = 1.0 / (1.0 - v_over_u)
print("\nlinearised |NTF| (quantiser noise -> bit), w = 0")
for f, g in zip((20, 100, 1000, 5000, 10000, 20000), ntf):
    print("  %6d Hz  %7.2f dB" % (f, 20 * np.log10(abs(g))))
print("\nsum(A) = %.12g   sum(B) = %.12g   sum = %.12g"
      % (sum(A), sum(B), sum(A) + sum(B)))
print("a5 + b5 = %.12g" % (A[5] + B[5]))