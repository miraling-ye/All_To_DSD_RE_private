"""Trace max|state| over time for the verified model.

An N-fold integrator is MARGINALLY stable by design: state growth is polynomial
and the 1-bit quantiser is supposed to limit-cycle it.  The question is whether
it limits or runs away.
"""
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import final_interp

SYSR = 176400.0

A = [0.816548258445458, -3.7393482705535, 6.87675865807705,
     -6.34586541253185, 2.9375122501329, -0.545510875177145]
B = [5.1812493674, -11.2518431683112, 13.1100289679614,
     -8.64532602633286, 3.06028537571256, -0.454489124822854]
D8 = 12.0
N = 6


def fma(a, b, c):
    return float(FR(a) * FR(b) + FR(c))


def trace(buf, cap, q5init=0.0, mark=2000):
    q = [0.0] * N
    q5 = q5init
    worst = 0.0
    rows = []
    nb = sum(1 for _ in range(min(cap, len(buf))))
    for i in range(nb):
        tbl = buf[i]
        v = q[0] * A[0]
        v = fma(q[1], A[1], v); v = fma(q[2], A[2], v)
        v = fma(q[3], A[3], v); v = fma(q[4], A[4], v)
        v = fma(tbl, D8, v); v = fma(q5, A[5], v)
        u = q[0] * B[0]
        u = fma(q[1], B[1], u); u = fma(q[2], B[2], u)
        u = fma(q[3], B[3], u); u = fma(q[4], B[4], u)
        u = fma(q5, B[5], u)
        bit = 1 if v >= 0.0 else 0
        qq = 1.0 if v < 0.0 else -1.0
        tot = (u + v) + qq
        q = [tot, q[0], q[1], q[2], q[3], q[4]]
        m = max(abs(x) for x in q)
        worst = max(worst, m)
        if i % mark == 0:
            rows.append((i, m, worst, bit))
        if not (abs(tot) < 1e12):
            return rows, "BLEW UP at %d (|q|=%.3g)" % (i, m), i
    return rows, "bounded, worst=%.4g" % worst, nb


if __name__ == "__main__":
    nfr = 2048
    t = np.arange(nfr) / SYSR
    for peak in (1.0, 0.1, 0.01):
        buf = final_interp.interpolate(list(peak * np.sin(2 * np.pi * 1000.0 * t)))
        rows, verdict, nb = trace(buf, 32 * nfr)
        print("=" * 100)
        print("peak=%.3f   d8=%.1f   -> %s   (%d samples)" % (peak, D8, verdict, nb))
        print("   %10s %14s %14s %6s" % ("i", "|q|", "worst", "bit"))
        for i, m, w, b in rows[:14]:
            print("   %10d %14.6g %14.6g %6d" % (i, m, w, b))