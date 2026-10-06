"""FINAL: complete interpolator model, verified against Unicorn sample by sample.

Loop structure (0x1a1a0 - 0x1a310) -- expansion AND biquad are both inside the
x8 loop, so each stage re-creates the zero-stuffed pair array from the previous
stage's output:

    src = pcm                                     (from memcpy, len = frame_count)
    for x8 = 0 .. 4:
        thr = frame_count * 2**x8                 # thresholds[x8] @ h+0x1403A0
        for k in 0 .. thr-1:                      # expansion 0x1a1b4-0x1a200
            buf[2k]   = src[k]
            buf[2k+1] = 0
        st = [0]*6                                # fresh state per stage
        for n in 0 .. 2*thr-1:                   # biquad 0x1a250-0x1a310
            t   = buf[n]*d14 + st[1]*d15
            v   = st[5]*d9 + st[4]*d10 + (st[1]+t)*d11
            y   = v*d12 + st[4]*d13 + st[5]*d12
            st  = [t, t, st[1], v, v, st[4]]
            buf[n] = y
        src = buf[0 : 2*thr]                      # -> h+0xA03A0 via `str d0,[x4]`

After stage 4, buf is what the quantiser reads at 0x1a3dc (`ldr d7,[x8]`).
"""
import struct
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import uc_biquad

SO = "vendor_pull/lib64/libfiioaudio.so"
CA = dict(d9=0x7e90, d10=0x7eb8, d11=0x7f30, d12=0x7fe0,
          d13=0x7f70, d14=0x7ee0, d15=0x7ee8)


def coefs():
    d = open(SO, "rb").read()
    po, = struct.unpack_from("<Q", d, 0x20)
    ps, pn = struct.unpack_from("<HH", d, 0x36)
    segs = []
    for i in range(pn):
        o = po + i * ps
        if struct.unpack_from("<I", d, o)[0] == 1:
            off, va, _p, fsz, _m, _a = struct.unpack_from("<QQQQQQ", d, o + 8)
            segs.append((va, off, fsz))

    def rd(a):
        for va, off, fsz in segs:
            if va <= a < va + fsz:
                return struct.unpack_from("<d", d, off + a - va)[0]
        raise KeyError(hex(a))

    return {k: rd(a) for k, a in CA.items()}


C = coefs()


def interpolate(pcm):
    """Reproduce the AArch64 instruction sequence exactly, one rounding per op.

    0x1a258  fmul  d0, d0, d14          u  = mul(buf[i], d14)     (one rounding)
    0x1a2ac  fmadd d0, d1, d15, d0      t  = fma(p, d15, u)
    0x1a2b4  fmul  d3, d2, d9           v1 = mul(r, d9)
    0x1a2bc  fadd  d5, d1, d0           s  = add(p, t)
    0x1a2c4  fmadd d3, d4, d10, d3      v2 = fma(q, d10, v1)
    0x1a2cc  fmadd d3, d5, d11, d3      v  = fma(s, d11, v2)
    0x1a2d0  fmul  d5, d3, d12          o1 = mul(v, d12)
    0x1a2dc  fmadd d5, d4, d13, d5      o2 = fma(q, d13, o1)
    0x1a2e0  fmadd d0, d2, d12, d5      y  = fma(r, d12, o2)

    d1 = mem[+0x98] = p,  d2 = mem[+0xB8] = r,  d4 = mem[+0xB0] = q
    """
    from fractions import Fraction as FR

    def fma(a, b, c):
        return float(FR(a) * FR(b) + FR(c))

    n = len(pcm)
    buf = [0.0] * (2 * n * 32)
    src = list(pcm)
    for x8 in range(5):
        thr = n * (1 << x8)
        for k in range(thr):
            buf[2 * k] = src[k] if k < len(src) else 0.0
            buf[2 * k + 1] = 0.0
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
            y = fma(r, C["d12"], o2)
            p, q, r = t, v, q
            out.append(y)
        buf[:2 * thr] = out
        src = out
    # BUG (found 2026-10-05): this used to `return buf`, whose length is 64*n
    # with the last 32*n never written -- i.e. 2x too long, second half all
    # zeros.  The real output is the last stage's `src`, length exactly 32*n
    # (five 2x zero-stuffing stages, verified by length invariant in
    # vendor_pull/re/len_trace.py).  Returning `buf` silently doubled every
    # analysis, stretching the frequency axis by 2x.
    return src


if __name__ == "__main__":
    frames = int(sys.argv[1]) if len(sys.argv) > 1 else 128
    arg6 = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    uc, log = uc_biquad.run(frames=frames, arg6=arg6, history="zero")
    H = uc_biquad.HANDLE
    N = 4096
    tbl = list(struct.unpack("<%dd" % N, bytes(uc.mem_read(H + 0x203A0, N * 8))))
    print("Unicorn: %d biquad iterations, err=%s" % (log["iters"], log["err"]))

    pcm = [float((i + 1) * 256) for i in range(frames)]
    mine = interpolate(pcm)

    n = 512
    exact = sum(1 for i in range(n) if tbl[i] == mine[i])
    print("bit-exact over first %d: %d / %d  (%.1f%%)" % (n, exact, n, 100.0 * exact / n))
    first = next((i for i in range(n) if tbl[i] != mine[i]), None)
    if first is None:
        print("\nFULL MATCH on the first %d samples." % n)
        print("sample 0..7:")
        for i in range(8):
            print("   [%d] %.17g" % (i, tbl[i]))
    else:
        print("first mismatch at %d" % first)
        for i in range(max(0, first - 3), min(n, first + 5)):
            print("   [%d] uc %.17g   model %.17g   %s"
                  % (i, tbl[i], mine[i], "==" if tbl[i] == mine[i] else "DIFF"))
    print("\nbit-exact over the whole %d compared: %d"
          % (N, sum(1 for i in range(N) if tbl[i] == mine[i])))