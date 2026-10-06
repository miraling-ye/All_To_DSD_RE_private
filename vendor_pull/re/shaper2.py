"""Shaper==2 (the FACTORY DEFAULT, 4 taps) with its real runtime coefficients.

Structure from 0x1a544-0x1a5a0:
    ldp d0,d1,[x10]        -> s0,s1
    ldp d3,d4,[x10,#0x10]  -> s2,s3
    v = s0*d16 + s1*d17 + s2*d18 + tbl*d8 + s3*d19
    u = s0*d20 + s1*d21 + s2*d22 + s3*d23
    fcmp v,#0 ; q = (v<0)? +1 : -1 ; bit = (v>=0)
    new = (u+v)+q
    s2 -> slot3 ; {s0,s1} -> slot1,2 ; new -> slot0     (old s3 dropped)
=> 4-deep delay line, slot0 newest, no branch, no limiter.
"""
import struct
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\vendor_pull\re")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
from uc_quant import build, INPUT, STACK, TLS  # noqa: E402
from unicorn import UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED  # noqa: E402
from unicorn.arm64_const import *  # noqa: E402

import final_interp  # noqa: E402

PRE, CMP, POST = 0x1a544, 0x1a578, 0x1a5a0


def fma(a, b, c):
    return float(FR(a) * FR(b) + FR(c))


def run(frames=64, arg6=4, stop_pc=0x1a14c):
    uc = build()
    nb = frames * 6
    b = bytearray(nb)
    for i in range(frames):
        w = (i + 1) * 256
        b[i * 6] = (w >> 8) & 0xFF
        b[i * 6 + 1] = (w >> 16) & 0xFF
        b[i * 6 + 2] = (w >> 24) & 0xFF
        b[i * 6 + 3] = b[i * 6 + 4] = 0
        b[i * 6 + 5] = 0x80
    uc.mem_write(INPUT, bytes(b))
    sp = STACK + 0x200000 - 0x800
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X29, sp + 0x170)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)
    for r, v in ((UC_ARM64_REG_X0, INPUT), (UC_ARM64_REG_X2, nb),
                 (UC_ARM64_REG_X3, 0x18), (UC_ARM64_REG_X5, 1),
                 (UC_ARM64_REG_X6, 2), (UC_ARM64_REG_X7, arg6)):
        uc.reg_write(r, v)

    rows, coef = [], {}

    def dbl(u, r):
        return struct.unpack("<d", struct.pack("<Q", u.reg_read(r)))[0]

    def md(u, a):
        return struct.unpack("<d", bytes(u.mem_read(a, 8)))[0]

    def h_tpidr(u, a, s, _):
        u.mem_write(TLS + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DE0DE))
        u.reg_write(UC_ARM64_REG_X10, 0xC0DEC0DEC0DE0DE)
        u.reg_write(UC_ARM64_REG_PC, a + 4)
        u.reg_write(14, TLS)

    def h_memcpy(u, a, s, _):
        x0, x1, x2 = (u.reg_read(r) for r in
                      (UC_ARM64_REG_X0, UC_ARM64_REG_X1, UC_ARM64_REG_X2))
        u.mem_write(x0, bytes(u.mem_read(x1, x2)))
        u.reg_write(UC_ARM64_REG_X0, x0)
        u.reg_write(UC_ARM64_REG_PC, u.reg_read(UC_ARM64_REG_LR))

    def h_pre(u, a, s, _):
        try:
            x10 = u.reg_read(UC_ARM64_REG_X10)
            c = dict(A0=dbl(u, UC_ARM64_REG_D16), A1=dbl(u, UC_ARM64_REG_D17),
                     A2=dbl(u, UC_ARM64_REG_D18), A3=dbl(u, UC_ARM64_REG_D19),
                     B0=dbl(u, UC_ARM64_REG_D20), B1=dbl(u, UC_ARM64_REG_D21),
                     B2=dbl(u, UC_ARM64_REG_D22), B3=dbl(u, UC_ARM64_REG_D23))
            st = list(struct.unpack("<4d", bytes(u.mem_read(x10, 32))))
            tbl = md(u, u.reg_read(UC_ARM64_REG_X8))
        except Exception:
            return
        if not coef:
            coef.update(c)
        rows.append(dict(s=st, coef=c, tbl=tbl, d8=dbl(u, UC_ARM64_REG_D8),
                         x10=x10, v=None, s0new=None, bit=None,
                         x21=u.reg_read(UC_ARM64_REG_X21)))

    def h_cmp(u, a, s, _):
        if rows:
            rows[-1]["v"] = dbl(u, UC_ARM64_REG_D1)

    def h_post(u, a, s, _):
        if rows:
            try:
                rows[-1]["s0new"] = md(u, rows[-1]["x10"])
                rows[-1]["bit"] = bytes(u.mem_read(rows[-1]["x21"], 1))[0]
            except Exception:
                pass

    for addr, fn in ((0x19dc0, h_tpidr), (0x1e040, h_memcpy),
                     (PRE, h_pre), (CMP, h_cmp), (0x1a424, h_post)):
        uc.hook_add(UC_HOOK_CODE, fn, begin=addr, end=addr)

    def unm(u, ac, addr, size, v, _):
        u.emu_stop()
        return False
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, unm)
    uc.emu_start(0x19d90, stop_pc, count=200_000_000)
    return coef, rows


def sfsr(bits, sr, tone=1000.0):
    x = 2.0 * np.asarray(bits, dtype=np.float64) - 1.0
    k = np.ones(16) / 16.0
    y = np.convolve(x, k, mode="same")[::16]
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / sr)
    band = (fr >= 20) & (fr <= 20000)
    near = np.abs(fr - tone) < 25
    i = int(np.argmax(np.where(near, sp, 0.0)))
    t, r = float(sp[i]), float(np.sqrt((sp[band & ~near] ** 2).sum()))
    return t, r, (20 * np.log10(t / r) if r > 0 else float("inf"))


if __name__ == "__main__":
    coef, rows = run(frames=64)
    rs = [r for r in rows if r["v"] is not None]
    print("shaper==2 samples: %d" % len(rs))
    if not rs:
        raise SystemExit("no capture")
    A = [coef["A%d" % i] for i in range(4)]
    B = [coef["B%d" % i] for i in range(4)]
    print("\n=== runtime coefficients (shaper 2) ===")
    for i in range(4):
        print("  A%d=%+.17g   B%d=%+.17g" % (i, A[i], i, B[i]))
    print("  sum(A)=%+.9f sum(B)=%.9f sum=%.9f"
          % (sum(A), sum(B), sum(A) + sum(B)))
    c = [1.0] + [-(A[i] + B[i]) for i in range(4)]
    print("  max |closed-loop pole| = %.9f"
          % np.max(np.abs(np.roots(c))))

    # bit-exactness of the 4-tap model over the first small-state samples
    for n in (1, 4, 8, 16, 32):
        s = list(rs[0]["s"])
        ok = okb = 0
        for r in rs[:n]:
            v = s[0] * A[0]
            for k in range(1, 4):
                v = fma(s[k], A[k], v)
            v = fma(r["tbl"], r["d8"], v)
            u = s[0] * B[0]
            for k in range(1, 4):
                u = fma(s[k], B[k], u)
            new = (u + v) + (1.0 if v < 0 else -1.0)
            ok += (v == r["v"])
            okb += (new == r["s0new"])
            s = [new] + s[:3]
        print("  first %-3d samples: v %d/%d  s0 %d/%d" % (n, ok, n, okb, n))

    # stability of the 4-tap model with a bounded real signal
    SYSR = 176400.0
    print("\n=== bounded-signal stability (4-tap) ===")
    nfr = 8192
    t = np.arange(nfr) / SYSR
    base = final_interp.interpolate(list(0.5 * np.sin(2 * np.pi * 1000.0 * t)))
    pk = max(abs(x) for x in base)
    print("  interpolated peak for 0.5 input = %.5g" % pk)
    print("%9s %9s %12s %10s %11s %8s" % ("scale", "v drive", "max|state|",
                                           "tone", "in-band", "SFSR"))
    for sc in (1, 2, 4, 8, 16, 32, 64, 128, 256):
        s = [0.0] * 4
        bits = []
        bad = False
        buf = [x * sc for x in base]
        for i in range(min(65536, len(buf))):
            v = s[0] * A[0]
            for k in range(1, 4):
                v = fma(s[k], A[k], v)
            v = fma(buf[i], 12.0, v)
            u = s[0] * B[0]
            for k in range(1, 4):
                u = fma(s[k], B[k], u)
            new = (u + v) + (1.0 if v < 0 else -1.0)
            s = [new] + s[:3]
            bits.append(1 if v >= 0 else 0)
            if not (abs(new) < 1e9):
                bad = True
                break
        if bad:
            print("%9d %9.4g %12s %10s %11s %8s" % (sc, pk * sc * 12, "inf", "-", "-", "-"))
            continue
        tt, rr, ss = sfsr(bits, SYSR)
        print("%9d %9.4g %12.4g %10.5f %11.3e %8.1f"
              % (sc, pk * sc * 12, max(abs(x) for x in s), tt, rr, ss))