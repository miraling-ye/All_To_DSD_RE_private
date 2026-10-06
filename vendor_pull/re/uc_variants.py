"""Which delay-line variant actually reproduces the capture?

V1  6-deep shift      s = [new, s0..s4]                 (all six taps live)
V2  5-deep shift      s = [new, s0..s3], slot5 constant (what uc_quant.py claimed)
V3  reverse shift     s = [s1..s5, new]                 (slot5 = newest)
V4  no shift, slot0 = accumulator, taps read slot0..4 all new
"""
import struct
import sys
from fractions import Fraction as FR

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
sys.path.insert(0, r"H:\ALL_TO_DSD\vendor_pull\re")
from uc_coef2 import run  # noqa: E402


def fma(a, b, c):
    return float(FR(a) * FR(b) + FR(c))


def sim(rs, A, B, variant, d8):
    s = list(rs[0]["s"])
    s5const = s[5]
    okv = oks = okb = 0
    n = len(rs)
    for r in rs:
        st = list(s)
        if variant == "V2":
            st[5] = s5const
        v = st[0] * A[0]
        for k in range(1, 6):
            v = fma(st[k], A[k], v)
        v = fma(r["tbl"], r["d8"], v)          # the input term
        u = st[0] * B[0]
        for k in range(1, 6):
            u = fma(st[k], B[k], u)
        q = 1.0 if v < 0.0 else -1.0
        bit = 1 if v >= 0.0 else 0
        new = (u + v) + q
        okv += (v == r["v"])
        oks += (new == r["s0new"])
        okb += (bit == r["bit"])
        if variant == "V1":
            s = [new] + s[:5]
        elif variant == "V2":
            s = [new] + s[:4] + [s5const]
        elif variant == "V3":
            s = s[1:] + [new]
        else:
            s = [new] * 6
    return okv, oks, okb, n


if __name__ == "__main__":
    coef, rows = run(frames=64)
    rs = [r for r in rows if r["v"] is not None and r["s0new"] is not None]
    A = [coef["A%d" % i] for i in range(6)]
    B = [coef["B%d" % i] for i in range(6)]
    d8 = rs[0]["d8"]
    print("samples: %d   d8=%s" % (len(rs), d8))

    # the capture diverges (|state| ~ 1e15), so a model can only be
    # discriminated while the state is still small -> score the first few samples
    N = 16
    print("\nstate magnitude of the capture (first 10): %s"
          % ["%.3g" % max(abs(x) for x in r["s"]) for r in rs[:10]])
    print("\nfirst-sample match as a function of how many samples we score:")
    print("%-5s %-8s %-12s %-12s %-12s" % ("N", "var", "v", "s0", "bit"))
    for n in (1, 2, 3, 4, 6, 8, 12, 16):
        line = []
        for var in ("V1", "V2", "V3", "V4"):
            a, b, c, _ = sim(rs[:n], A, B, var, d8)
            line.append("%s:%d/%d/%d" % (var, a, b, c))
        print("%-5d %s" % (n, "  ".join(line)))

    print("\nper-sample detail, first 6 samples, V1 vs V2:")
    for var in ("V1", "V2"):
        s = list(rs[0]["s"])
        c5 = s[5]
        print("  --- %s" % var)
        for r in rs[:6]:
            st = list(s)
            if var == "V2":
                st[5] = c5
            v = st[0] * A[0]
            for k in range(1, 6):
                v = fma(st[k], A[k], v)
            v = fma(r["tbl"], r["d8"], v)
            u = st[0] * B[0]
            for k in range(1, 6):
                u = fma(st[k], B[k], u)
            new = (u + v) + (1.0 if v < 0 else -1.0)
            print("     v=%+.6e (dev %+.3e)  s0new=%+.6e (dev %+.3e)  bit=%d(dev %d)"
                  % (v, v - r["v"], new, new - r["s0new"],
                     1 if v >= 0 else 0, r["bit"]))
            s = ([new] + s[:5]) if var == "V1" else ([new] + s[:4] + [c5])