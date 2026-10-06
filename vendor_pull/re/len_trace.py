"""Length-invariant localisation of the x2 -- no frequency assumptions.

Knuth-style stage trace on the real firmware structure: five 2x zero-insertion +
biquad stages must give 1 -> 2 -> 4 -> 8 -> 16 -> 32 scalars per input scalar.
Also an impulse test to expose any hidden repeat/interleave/reshape.
"""
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import final_interp
from final_interp import interpolate
from fractions import Fraction as FR

C = final_interp.C


def stage(src):
    """One firmware stage: expand x2 (src[k] at even, 0 at odd), then biquad."""
    thr = len(src)
    buf = [0.0] * (2 * thr)
    for k in range(thr):
        buf[2 * k] = src[k]
        buf[2 * k + 1] = 0.0

    def fma(a, b, c):
        return float(FR(a) * FR(b) + FR(c))

    p = q = r = 0.0
    out = []
    for i in range(2 * thr):
        u = buf[i] * C["d14"]
        t = fma(p, C["d15"], u)
        v1 = r * C["d9"]
        s = p + t
        v2 = fma(q, C["d10"], v1)
        v = fma(s, C["d11"], v2)
        o1 = v * C["d12"]
        o2 = fma(q, C["d13"], o1)
        out.append(fma(r, C["d12"], o2))
        p, q, r = t, v, q
    return out


def trace(x, label):
    print("--- %s" % label)
    print("    input_scalar_samples = %d" % len(x))
    src = list(x)
    for st in range(5):
        src = stage(src)
        nz = [i for i, v in enumerate(src) if v != 0.0]
        tag = ""
        if nz:
            tag = "  nonzero: %d  first=%d  last=%d" % (len(nz), nz[0], nz[-1])
        else:
            tag = "  all zeros"
        print("    stage%d output_scalar_samples = %-6d ratio=%.0f%s"
              % (st + 1, len(src), len(src) / float(len(x)), tag))
    return src


if __name__ == "__main__":
    print("=== A. length invariant, single scalar ===")
    trace([1.0], "mono, 1 scalar")
    print()
    print("=== B. length invariant, 5 scalars ===")
    trace([1.0, 2.0, 3.0, 4.0, 5.0], "mono, 5 scalars")
    print()
    print("=== C. impulse ===")
    imp = [0.0] * 8
    imp[0] = 1.0
    trace(imp, "impulse at index 0 of 8")
    print()
    print("=== D. what interpolate() actually returns ===")
    for n in (1, 2, 8, 128):
        x = [float(i + 1) for i in range(n)]
        got = interpolate(x)
        nz = len([v for v in got if v != 0.0])
        tail_zero = all(v == 0.0 for v in got[n * 32:])
        print("    n=%-4d returned=%-6d  32n=%-6d  nonzero=%-6d  "
              "tail(from 32n) all zero: %s"
              % (n, len(got), n * 32, nz, tail_zero))
    print()
    print("=== E. correct output = src (last stage), length 32n ===")
    for n in (1, 8, 128):
        src = [float(i + 1) for i in range(n)]
        for _ in range(5):
            src = stage(src)
        print("    n=%-4d true output length = %d  (ratio %d)"
              % (n, len(src), len(src) // n))