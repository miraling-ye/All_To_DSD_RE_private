"""Read the quantiser's coefficients AT RUNTIME and re-validate, per channel.

Fixes over the previous attempt:
  * split the capture by channel (x28) - rows alternate ch0/ch1, they are NOT
    one delay line
  * read the new s0 and the emitted bit at 0x1a424, i.e. AFTER the stores at
    0x1a410/0x1a418/0x1a41c/0x1a420

Register->coefficient map from 0x1a38c-0x1a3f0:
    A0=d25 A1=d27 A2=d28 A3=[x12+0x10] A4=[x13+0xf58] A5=[x14+0xec0]
    B0=[x15+0xe50] B1=[x16+0xff8] B2=[x17+0x18]
    B3=[x0+0xfb8]  B4=[x1+0xe58]  B5=[x2+0xe80]
State: 6 doubles at x10 = s0..s5, slot0 newest.
Shift (0x1a410-0x1a420): new->s0, old{s0,s1}->s1,s2, old{s2,s3}->s3,s4,
old s4->s5, old s5 dropped.
"""
import struct
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\vendor_pull\re")
from uc_quant import build, INPUT, STACK, TLS  # noqa: E402
from unicorn import UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED  # noqa: E402
from unicorn.arm64_const import *  # noqa: E402


def fma(a, b, c):
    return float(FR(a) * FR(b) + FR(c))


def run(frames=64, arg6=4, shaper=1, stop_pc=0x1a14c):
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
                 (UC_ARM64_REG_X6, shaper), (UC_ARM64_REG_X7, arg6)):
        uc.reg_write(r, v)

    rows = []
    coef = {}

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

    def h_pre(u, a, s, _):                  # 0x1a3a0
        R = u.reg_read
        x10 = R(UC_ARM64_REG_X10)
        try:
            c = dict(A0=dbl(u, UC_ARM64_REG_D25), A1=dbl(u, UC_ARM64_REG_D27),
                     A2=dbl(u, UC_ARM64_REG_D28),
                     A3=md(u, R(UC_ARM64_REG_X12) + 0x10),
                     A4=md(u, R(UC_ARM64_REG_X13) + 0xf58),
                     A5=md(u, R(UC_ARM64_REG_X14) + 0xec0),
                     B0=md(u, R(UC_ARM64_REG_X15) + 0xe50),
                     B1=md(u, R(UC_ARM64_REG_X16) + 0xff8),
                     B2=md(u, R(UC_ARM64_REG_X17) + 0x18),
                     B3=md(u, R(UC_ARM64_REG_X0) + 0xfb8),
                     B4=md(u, R(UC_ARM64_REG_X1) + 0xe58),
                     B5=md(u, R(UC_ARM64_REG_X2) + 0xe80))
            st = list(struct.unpack("<6d", bytes(u.mem_read(x10, 48))))
        except Exception:
            return
        if not coef:
            coef.update(c)
        rows.append(dict(ch=R(UC_ARM64_REG_X28), s=st, coef=c,
                         d8=dbl(u, UC_ARM64_REG_D8), x10=x10,
                         x21=R(UC_ARM64_REG_X21), v=None,
                         s0new=None, bit=None))

    def h_tbl(u, a, s, _):                 # 0x1a3dc, before ldr d7,[x8]
        if rows:
            try:
                rows[-1]["tbl"] = md(u, u.reg_read(UC_ARM64_REG_X8))
            except Exception:
                pass

    def h_v(u, a, s, _):                    # 0x1a3f4
        if rows:
            rows[-1]["v"] = dbl(u, UC_ARM64_REG_D2)

    def h_qsel(u, a, s, _):                 # 0x1a400, before fcsel d1, d26, d24, lt
        if rows:
            rows[-1]["qneg"] = dbl(u, UC_ARM64_REG_D26)   # taken when v < 0
            rows[-1]["qpos"] = dbl(u, UC_ARM64_REG_D24)   # taken when v >= 0

    def h_post(u, a, s, _):                 # 0x1a424, after all stores
        if rows:
            try:
                rows[-1]["s0new"] = md(u, rows[-1]["x10"])
                rows[-1]["bit"] = bytes(u.mem_read(rows[-1]["x21"], 1))[0]
            except Exception:
                pass

    for addr, fn in ((0x19dc0, h_tpidr), (0x1e040, h_memcpy),
                     (0x1a3a0, h_pre), (0x1a3dc, h_tbl), (0x1a3f4, h_v),
                     (0x1a400, h_qsel), (0x1a424, h_post)):
        uc.hook_add(UC_HOOK_CODE, fn, begin=addr, end=addr)

    def unm(u, ac, addr, size, v, _):
        u.emu_stop()
        return False
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, unm)
    uc.emu_start(0x19d90, stop_pc, count=200_000_000)
    return coef, rows


if __name__ == "__main__":
    coef, rows = run(frames=64)
    print("samples captured: %d   channels: %s"
          % (len(rows), sorted({r["ch"] for r in rows})))
    A = [coef["A%d" % i] for i in range(6)]
    B = [coef["B%d" % i] for i in range(6)]
    print("\n=== runtime coefficients ===")
    for i in range(6):
        print("  A%d=%+.17g   B%d=%+.17g" % (i, A[i], i, B[i]))
    print("  sum(A)=%+.9f sum(B)=%.9f sum=%.9f"
          % (sum(A), sum(B), sum(A) + sum(B)))
    c = [1.0] + [-(A[i] + B[i]) for i in range(6)]
    print("  max |closed-loop pole| = %.9f"
          % np.max(np.abs(np.roots(c))))

    for ch in sorted({r["ch"] for r in rows}):
        rs = [r for r in rows if r["ch"] == ch and r["v"] is not None]
        if not rs:
            continue
        s = list(rs[0]["s"])
        okv = oks = okb = 0
        for r in rs:
            v = s[0] * A[0]
            for k in range(1, 6):
                v = fma(s[k], A[k], v)
            u = s[0] * B[0]
            for k in range(1, 6):
                u = fma(s[k], B[k], u)
            q = 1.0 if v < 0.0 else -1.0
            bit = 1 if v >= 0.0 else 0
            new = (u + v) + q
            okv += (v == r["v"])
            oks += (new == r["s0new"])
            okb += (bit == r["bit"])
            s = [new] + s[:5]
        n = len(rs)
        print("\n=== ch%d: 6-deep model ===" % ch)
        print("  samples %d | v %d/%d | s0 %d/%d | bit %d/%d"
              % (n, okv, n, oks, n, okb, n))
        mx = max(max(abs(x) for x in r["s"]) for r in rs)
        print("  max |state| observed in capture = %.4g" % mx)
        print("  d8 = %s" % sorted({r["d8"] for r in rs}))