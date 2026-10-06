"""Reproduce the quantiser bit-exactly from the captured state.

The stability of the loop is a separate question (the harness feeds raw 24-bit
values, which are far too large); what is verified here is that the ARITHMETIC
and the state update are reproduced exactly.

Per output sample, following the register order of 0x1a388-0x1a430:
    v  = fmul s0*A0
       + fma s1*A1 + s2*A2 + s3*A3 + s4*A4 + tbl*d8 + s5*A5
    u  = fmul s0*B0
       + fma s1*B1 + s2*B2 + s3*B3 + s4*B4 + s5*B5
    q  = +1 if v < 0 else -1 ;  bit = (v >= 0)
    s0 <- (u + v) + q ; s1<-s0 ; s2<-s1 ; s3<-s2 ; s4<-s3 ; slot5 unchanged
"""
import struct
import sys
from fractions import Fraction as FR

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import uc_quant


def fma(a, b, c):
    return float(FR(a) * FR(b) + FR(c))


C = uc_quant.C
A = [C["A%d" % i] for i in range(6)]
B = [C["B%d" % i] for i in range(6)]


def step(s, tbl, d8):
    p, q2, r, s2_, s3_, s5 = s[0], s[1], s[2], s[3], s[4], s[5]
    v = p * A[0]
    v = fma(q2, A[1], v)
    v = fma(r, A[2], v)
    v = fma(s2_, A[3], v)
    v = fma(s3_, A[4], v)
    v = fma(tbl, d8, v)
    v = fma(s5, A[5], v)
    u = p * B[0]
    u = fma(q2, B[1], u)
    u = fma(r, B[2], u)
    u = fma(s2_, B[3], u)
    u = fma(s3_, B[4], u)
    u = fma(s5, B[5], u)
    bit = 1 if v >= 0.0 else 0
    qq = 1.0 if v < 0.0 else -1.0
    tot = (u + v) + qq
    return tot, v, bit, [tot, p, q2, r, s2_, s3_, s5]


if __name__ == "__main__":
    frames = int(sys.argv[1]) if len(sys.argv) > 1 else 128
    arg6 = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    uc, rows = uc_quant.run(frames=frames, arg6=arg6)
    print("captured %d quantiser samples; channels %s; d8 = %s"
          % (len(rows), sorted({r["ch"] for r in rows}), sorted({r["d8"] for r in rows})))

    ch0 = [r for r in rows if r["ch"] == 0]
    s = list(ch0[0]["s"])
    ok_v = ok_u = ok_bit = 0
    n = min(len(ch0), 40)
    print("\n%-4s %-24s %-24s %-5s %-24s %-24s"
          % ("n", "v (unicorn)", "v (model)", "bit", "u+q (unicorn)", "u+q (model)"))
    for i in range(n):
        r = ch0[i]
        tot, v, bit, ns = step(s, r["tbl"], r["d8"])
        if v == r["v"]:
            ok_v += 1
        if tot == r["u"]:
            ok_u += 1
        if r["v"] is not None and (r["v"] >= 0.0) == (bit == 1):
            ok_bit += 1
        if i < 10:
            print("%-4d %-24.17g %-24.17g %-5s %-24.17g %-24.17g"
                  % (i, r["v"], v, bit, r["u"], tot))
        s = ns

    print()
    print("bit-exact  v: %d/%d   (u+q): %d/%d   bit agree: %d/%d"
          % (ok_v, n, ok_u, n, ok_bit, n))

    # also verify the tbl column against the closed interpolator model
    import final_interp
    pcm = [float((i + 1) * 256) for i in range(frames)]
    ref = final_interp.interpolate(pcm)
    n2 = min(len(ch0), 64)
    same = sum(1 for i in range(n2) if ch0[i]["tbl"] == ref[i])
    print("tbl matches final_interp.interpolate(): %d/%d" % (same, n2))