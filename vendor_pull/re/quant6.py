"""CORRECTED quantiser model.

Derived from 0x1a388-0x1a424 (shaper==1 branch), not from assumption:

  reads   ldp d0,d1,[x10]        -> s0,s1
          ldp d3,d5,[x10,#0x10]  -> s2,s3
          ldp d1,d6,[x10,#0x20]  -> s4,s5      <- slot5 IS read
  writes  str  d0,[x10]          -> new s0 -> slot0
          stur q4,[x10,#8]        -> old{s0,s1} -> slot1,2
          stur q3,[x10,#0x18]     -> old{s2,s3} -> slot3,4
          str  d2,[x10,#0x28]     -> old s4 -> slot5
          old s5 dropped

=> 6-deep delay line, slot0 = newest, all six taps live.
   The earlier 5-tap model (slot5 held constant) was wrong.
"""
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import final_interp

FS = 2822400.0
SYSR = 176400.0
D8 = 12.0

# index-paired: A[k] and B[k] both multiply s_k
A = [0.816548258445458, -3.7393482705535, 6.87675865807705,
     -6.34586541253185, 2.9375122501329, -0.545510875177145]
B = [5.1812493674, -11.2518431683112, 13.1100289679614,
     -8.64532602633286, 3.06028537571256, -0.454489124822854]


def fma(a, b, c):
    return float(FR(a) * FR(b) + FR(c))


def quantize(buf, d8=D8, cap=None, guard=1e6):
    n = 6
    s = [0.0] * n                      # slot0 newest .. slot5 oldest
    bits = []
    m = len(buf) if cap is None else min(cap, len(buf))
    for i in range(m):
        v = s[0] * A[0]
        for k in range(1, n):
            v = fma(s[k], A[k], v)
        v = fma(buf[i], d8, v)
        u = s[0] * B[0]
        for k in range(1, n):
            u = fma(s[k], B[k], u)
        bit = 1 if v >= 0.0 else 0
        qq = 1.0 if v < 0.0 else -1.0
        tot = (u + v) + qq
        s = [tot] + s[:n - 1]           # the real shift
        bits.append(bit)
        if not (abs(tot) < guard):
            return bits, float("inf"), i
    return bits, max(abs(x) for x in s), m


def sfsr(bits, tone=1000.0):
    x = 2.0 * np.asarray(bits, dtype=np.float64) - 1.0
    if len(x) < 8192:
        return float("nan")
    n = len(x)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(x * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / FS)
    band = (fr >= 20) & (fr <= 20000)
    near = np.abs(fr - tone) < 30
    k = int(np.argmax(np.where(near, sp, 0.0)))
    return 20 * np.log10(sp[k] / max(np.sqrt((sp[band & ~near] ** 2).sum()), 1e-30))


if __name__ == "__main__":
    print("sum(A)=%+.6f  sum(B)=%.6f  sum=%.6f" % (sum(A), sum(B), sum(A) + sum(B)))
    c = [1.0] + [-(A[i] + B[i]) for i in range(6)]
    print("closed-loop polynomial roots:")
    for r in np.roots(c):
        print("   %+.6f %+.6fj   |.|=%.6f" % (r.real, r.imag, abs(r)))
    print("   max |pole| = %.6f" % np.max(np.abs(np.roots(c))))

    nfr = 2048
    t = np.arange(nfr) / SYSR
    print()
    print("%8s %6s %12s %10s %8s" % ("peak", "d8", "max|state|", "mean bit", "SFSR"))
    for peak in (1.0, 0.5, 0.25, 0.1):
        buf = final_interp.interpolate(list(peak * np.sin(2 * np.pi * 1000.0 * t)))
        for d8 in (12.0, 6.0, 3.0):
            bits, mq, n = quantize(buf, d8=d8, cap=65536)
            mb = sum(bits) / len(bits)
            s = "  --  " if not np.isfinite(mq) else "%6.1f" % sfsr(bits)
            print("%8.3f %6.1f %12.5g %10.4f %8s" % (peak, d8, mq, mb, s))