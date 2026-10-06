"""Close the interpolator exactly: 5 cascaded 2x zero-stuff stages, one biquad each.

Loop structure recovered from 0x1a210-0x1a30c and confirmed by the iteration
count (7936 = 256*(2^5-1) = sum of 2*threshold[x8]):

    thresholds[x8] = 2^x8 * base,  base = frame_count>>1 = 128
    for x8 = 0..4:
        x3 = h + 48*x8                       state block (6 doubles at +0x210)
        x4 = h + 0xA03A0                     output pointer (reset per stage)
        x7 = x4 - 0x80000 = h + 0x203A0       in-place read pointer (reset too)
        for n in 0 .. 2*threshold[x8]-1:      process buf[n] IN PLACE
        -> each stage re-filters from offset 0, i.e. a cascade

Coefficients are the same registers for all five stages (d9..d15 loaded once).

Per-sample recurrence (state mem[x3+0x210 .. +0x238]):
    p = mem[+0x218], q = mem[+0x230], r = mem[+0x238]
    t   = buf[n]*d14 + p*d15
    v   = r*d9 + q*d10 + (p+t)*d11
    y   = v*d12 + q*d13 + r*d12
    mem = [t, t, p, v, v, q]
"""
import struct
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")

SO = "vendor_pull/lib64/libfiioaudio.so"
COEF_ADDR = dict(d9=0x7e90, d10=0x7eb8, d11=0x7f30, d12=0x7fe0,
                 d13=0x7f70, d14=0x7ee0, d15=0x7ee8)


def load_coefs():
    d = open(SO, "rb").read()
    po, = struct.unpack_from("<Q", d, 0x20)
    ps, pn = struct.unpack_from("<HH", d, 0x36)
    segs = []
    for i in range(pn):
        o = po + i * ps
        if struct.unpack_from("<I", d, o)[0] != 1:
            continue
        off, va, _p, fsz, msz, _a = struct.unpack_from("<QQQQQQ", d, o + 8)
        segs.append((va, off, fsz))
    out = {}
    for k, a in COEF_ADDR.items():
        for va, off, fsz in segs:
            if va <= a < va + fsz:
                out[k] = struct.unpack_from("<d", d, off + a - va)[0]
    return out


C = load_coefs()
d9, d10, d11, d12, d13, d14, d15 = (C["d9"], C["d10"], C["d11"], C["d12"],
                                    C["d13"], C["d14"], C["d15"])


def model(pcm, base):
    """pcm: doubles as produced by scvtf on the 24-bit left-justified value.
    base: frame_count>>1, i.e. threshold[0]."""
    # expansion: buf[2k] = pcm-ish, buf[2k+1] = 0, total 2*sum(thresholds)
    n_val = 31 * base                       # sum of thresholds = 31*base
    buf = [0.0] * (2 * n_val)
    for k in range(n_val):
        buf[2 * k] = pcm[k] if k < len(pcm) else 0.0
    states = [[0.0] * 6 for _ in range(5)]
    for x8 in range(5):
        thr = base * (1 << x8)
        n_iter = 2 * thr
        st = states[x8]
        for n in range(n_iter):
            p, q, r = st[1], st[4], st[5]
            t = buf[n] * d14 + p * d15
            v = r * d9 + q * d10 + (p + t) * d11
            y = v * d12 + q * d13 + r * d12
            st = [t, t, p, v, v, q]
            buf[n] = y
    return buf


if __name__ == "__main__":
    import uc_biquad

    frames = int(sys.argv[1]) if len(sys.argv) > 1 else 128
    arg6 = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    hist = sys.argv[3] if len(sys.argv) > 3 else "zero"

    uc, log = uc_biquad.run(frames=frames, arg6=arg6, history=hist)
    H = uc_biquad.HANDLE
    nbytes = frames * 6
    tbl = list(struct.unpack("<%dd" % 1024, bytes(uc.mem_read(H + 0x203A0, 1024 * 8))))
    outbuf = list(struct.unpack("<%dd" % 64, bytes(uc.mem_read(H + 0xA03A0, 64 * 8))))
    print("Unicorn: %d biquad iterations, err=%s" % (log["iters"], log["err"]))
    print("base (frame_count>>1) = %d   thresholds = %s"
          % (frames, [frames * (1 << i) for i in range(5)]))

    pcm = [float((i + 1) * 256) for i in range(frames)]
    mine = model(pcm, frames)

    n = min(len(tbl), len(mine), 64)
    print("\n%-5s %24s %24s %12s" % ("n", "unicorn h+0x203A0", "python model", "rel diff"))
    exact = 0
    for i in range(n):
        u, m = tbl[i], mine[i]
        if u == m:
            exact += 1
        if i < 20:
            rel = abs(u - m) / max(abs(u), 1e-30)
            print("%-5d %24.15g %24.15g %12.3e" % (i, u, m, rel))
    print("\nbit-exact over first %d: %d / %d" % (n, exact, n))
    if exact < n:
        print("\nfirst mismatch index:", next(i for i in range(n) if tbl[i] != mine[i]))
        print("  unicorn %.17g" % tbl[next(i for i in range(n) if tbl[i] != mine[i])])
        print("  model   %.17g" % mine[next(i for i in range(n) if tbl[i] != mine[i])])