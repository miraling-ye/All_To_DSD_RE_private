"""Close the interpolator: implement the biquad in Python and diff against Unicorn.

Chain (all dynamically confirmed):
    PCM  --24-bit left-justified--> double            (scvtf, x256)
        --memcpy-->  h+0xA03A0
        --expand-->  h+0x203A0 = [pcm0, 0, pcm1, 0, ...]   stride 16
        --biquad-->  read h+0x203A0, scale by d14, 2nd-order IIR,
                     write back to h+0x203A0 and h+0xA03A0
        --quantiser reads h+0x203A0

Biquad, from 0x1a25c-0x1a2e8, state mem[x3+0x210 .. x3+0x238] (6 doubles):
    p = mem[+0x218],  q = mem[+0x230],  r = mem[+0x238]
    t   = u + p*d15
    v   = r*d9 + q*d10 + (p + t)*d11
    out = v*d12 + q*d13 + r*d12
    mem[+0x210]=t  mem[+0x218]=t  mem[+0x220]=p  mem[+0x228]=v  mem[+0x230]=v  mem[+0x238]=q

Coefficients (adrp page base + immediate, confirmed by d14 matching the run):
    d9=0x7e90  d10=0x7eb8  d11=0x7f30  d12=0x7fe0  d13=0x7f70  d14=0x7ee0  d15=0x7ee8
"""
import struct
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

SO = "vendor_pull/lib64/libfiioaudio.so"


def rodata_doubles(addrs):
    d = open(SO, "rb").read()
    e_phoff, = struct.unpack_from("<Q", d, 0x20)
    ps, pn = struct.unpack_from("<HH", d, 0x36)
    out = {}
    for a in addrs:
        for i in range(pn):
            o = e_phoff + i * ps
            if struct.unpack_from("<I", d, o)[0] != 1:
                continue
            off, va, _p, fsz, msz, _a = struct.unpack_from("<QQQQQQ", d, o + 8)
            if va <= a < va + fsz:
                out[a] = struct.unpack_from("<d", d, off + a - va)[0]
    return out


COEF = rodata_doubles([0x7e90, 0x7eb8, 0x7f30, 0x7fe0, 0x7f70, 0x7ee0, 0x7ee8])
d9, d10, d11, d12, d13, d14, d15 = (COEF[0x7e90], COEF[0x7eb8], COEF[0x7f30],
                                    COEF[0x7fe0], COEF[0x7f70], COEF[0x7ee0], COEF[0x7ee8])
print("biquad coefficients from .rodata")
for n, v in (("d9", d9), ("d10", d10), ("d11", d11), ("d12", d12),
             ("d13", d13), ("d14", d14), ("d15", d15)):
    print("  %-4s = %+.15g" % (n, v))
print("  (d14 must match the emulated 0.224583424376)")
assert abs(d14 - 0.224583424376) < 1e-12, "d14 mismatch - address mapping wrong"
print()


def biquad_chain(pcm, n_iter=None, state=None):
    """pcm: list of doubles already scaled (24-bit left justified).
    Returns the filtered zero-stuffed sequence."""
    u = []
    for v in pcm:
        u.append(v)
        u.append(0.0)
    if n_iter is None:
        n_iter = len(u)
    st = state if state is not None else [0.0] * 6
    out = []
    for n in range(min(n_iter, len(u))):
        p, q, r = st[1], st[4], st[5]
        t = u[n] * d14 + p * d15
        v = r * d9 + q * d10 + (p + t) * d11
        y = v * d12 + q * d13 + r * d12
        out.append(y)
        st = [t, t, p, v, v, q]
    return out, st


def run_unicorn(frames=128, arg6=4, history="zero"):
    sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
    import uc_biquad
    uc, log = uc_biquad.run(frames=frames, arg6=arg6, history=history)
    tbl = struct.unpack("<%dd" % 512, bytes(uc.mem_read(uc_biquad.HANDLE + 0x203A0, 512 * 8)))
    return list(tbl), log


if __name__ == "__main__":
    frames = int(sys.argv[1]) if len(sys.argv) > 1 else 128
    arg6 = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    hist = sys.argv[3] if len(sys.argv) > 3 else "zero"

    uc_tbl, log = run_unicorn(frames, arg6, hist)
    print("Unicorn: %d biquad iterations, err=%s" % (log["iters"], log["err"]))

    # rebuild the PCM exactly as the harness does: w = (i+1)*256, left justified
    pcm = [float((i + 1) * 256) for i in range(frames)]
    mine, _ = biquad_chain(pcm)

    n = min(len(mine), len(uc_tbl), 256)
    print("\ncomparing first %d samples of h+0x203A0 after the biquad" % n)
    print("%5s %22s %22s %10s %s" % ("n", "unicorn", "python model", "abs diff", "rel"))
    bad = 0
    maxrel = 0.0
    for i in range(min(n, 16)):
        u, m = uc_tbl[i], mine[i]
        rel = abs(u - m) / max(abs(u), 1e-30)
        maxrel = max(maxrel, rel)
        if rel > 1e-12:
            bad += 1
        print("%5d %22.12f %22.12f %10.3e %.2e" % (i, u, m, abs(u - m), rel))
    exact = sum(1 for i in range(n) if uc_tbl[i] == mine[i])
    print()
    print("bit-exact: %d / %d   (max rel err %.3e)" % (exact, n, maxrel))