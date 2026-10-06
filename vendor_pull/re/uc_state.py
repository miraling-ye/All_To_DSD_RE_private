"""Pin down the per-sample biquad: log stage-0 tuples from Unicorn and compare.

x3 is reassigned at 0x1a24c (`add x3, x3, #0xb8`), so the state base at the store
hook is x3 - 0xb8; that was the bug in the earlier logging.
"""
import struct
import sys

from unicorn import Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED
from unicorn.arm64_const import *

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
SO = "vendor_pull/lib64/libfiioaudio.so"
HANDLE = 0x30000000
STACK, INPUT, TLS = 0x38000000, 0x36000000, 0x39000000
CD = dict(d9=0x7e90, d10=0x7eb8, d11=0x7f30, d12=0x7fe0, d13=0x7f70, d14=0x7ee0, d15=0x7ee8)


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
    return {k: next(struct.unpack_from("<d", d, off + a - va)
                    for va, off, fsz in segs if va <= a < va + fsz)
            for k, a in CD.items()}


C = coefs()


def build():
    uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
    d = open(SO, "rb").read()
    po, = struct.unpack_from("<Q", d, 0x20)
    ps, pn = struct.unpack_from("<HH", d, 0x36)
    for i in range(pn):
        o = po + i * ps
        if struct.unpack_from("<I", d, o)[0] != 1:
            continue
        off, va, _p, fsz, msz, _a = struct.unpack_from("<QQQQQQ", d, o + 8)
        b = va & ~0xFFF
        try:
            uc.mem_map(b, ((va + msz - b) + 0xFFF) & ~0xFFF)
        except Exception:
            pass
        if fsz:
            uc.mem_write(va, d[off:off + fsz])
    for b, s in ((HANDLE, 0x400000), (HANDLE - 0x100000, 0x100000),
                 (STACK, 0x200000), (INPUT, 0x400000), (TLS, 0x10000)):
        try:
            uc.mem_map(b, s)
        except Exception:
            pass
    uc.mem_write(0x1f410, struct.pack("<Q", HANDLE))
    return uc


def main(frames=128, arg6=4, cap=30):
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
                 (UC_ARM64_REG_X6, 1), (UC_ARM64_REG_X7, arg6)):
        uc.reg_write(r, v)

    rows = []
    stage = {"x8": None}

    def dbl(u, r):
        return struct.unpack("<d", struct.pack("<Q", u.reg_read(r)))[0]

    def h_tpidr(u, a, s, _):
        u.mem_write(TLS + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DEC0DE))
        u.reg_write(UC_ARM64_REG_X10, 0xC0DEC0DEC0DEC0DE)
        u.reg_write(UC_ARM64_REG_PC, a + 4)
        u.reg_write(14, TLS)

    def h_memcpy(u, a, s, _):
        x0, x1, x2 = (u.reg_read(r) for r in (UC_ARM64_REG_X0, UC_ARM64_REG_X1, UC_ARM64_REG_X2))
        u.mem_write(x0, bytes(u.mem_read(x1, x2)))
        u.reg_write(UC_ARM64_REG_X0, x0)
        u.reg_write(UC_ARM64_REG_PC, u.reg_read(UC_ARM64_REG_LR))

    def h_stage(u, a, s, _):        # 0x1a210: start of a new stage
        stage["x8"] = u.reg_read(UC_ARM64_REG_X8)

    def h_store(u, a, s, _):        # 0x1a2e4: str d0,[x7]  (d0 = y)
        x8 = stage["x8"]
        if x8 != 0 or len(rows) >= cap:
            return
        x3 = u.reg_read(UC_ARM64_REG_X3) - 0xB8      # undo the 0x1a24c reassignment
        x7 = u.reg_read(UC_ARM64_REG_X7)
        base = x3 + 0x210
        mem = struct.unpack("<6d", bytes(u.mem_read(base, 48)))
        rows.append(dict(x7=x7, p=mem[1], q=mem[4], r=mem[5],
                         mem0=mem[0], mem2=mem[2], mem3=mem[3],
                         y=dbl(u, UC_ARM64_REG_D0),
                         d5=dbl(u, UC_ARM64_REG_D5), d3=dbl(u, UC_ARM64_REG_D3),
                         x3=u.reg_read(UC_ARM64_REG_X3),
                         x19=u.reg_read(UC_ARM64_REG_X19),
                         x10=u.reg_read(UC_ARM64_REG_X10),
                         x11=u.reg_read(UC_ARM64_REG_X11),
                         x12=u.reg_read(UC_ARM64_REG_X12),
                         x13=u.reg_read(UC_ARM64_REG_X13),
                         x14=u.reg_read(UC_ARM64_REG_X14),
                         x15=u.reg_read(UC_ARM64_REG_X15)))

    for addr, fn in ((0x19dc0, h_tpidr), (0x1e040, h_memcpy),
                     (0x1a210, h_stage), (0x1a2e4, h_store)):
        uc.hook_add(UC_HOOK_CODE, fn, begin=addr, end=addr)

    def unm(u, ac, addr, size, v, _):
        u.emu_stop()
        return False
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, unm)
    uc.emu_start(0x19d90, 0x1a314, count=20_000_000)

    print("stage-0 tuples from Unicorn (state read AFTER the updates of 0x1a270..0x1a298)")
    print("%4s %12s %14s %14s %14s %20s" % ("n", "x7-h", "y", "d3", "d5", "state p/q/r after"))
    for i, r in enumerate(rows[:16]):
        print("%4d y=%16.9g  d3=%12.9g d5=%16.9g  state=[%+.6g %+.6g %+.6g]"
              % (i, r["y"], r["d3"], r["d5"], r["p"], r["q"], r["r"]))
        if i == 0:
            print("     x3=0x%x  x19=%d  (HANDLE=0x%x)" % (r["x3"], r["x19"], HANDLE))
            print("     x10=0x%x x11=0x%x x12=0x%x" % (r["x10"], r["x11"], r["x12"]))
            print("     x13=0x%x x14=0x%x x15=0x%x" % (r["x13"], r["x14"], r["x15"]))
            print("     expected state block: HANDLE+0x210 = 0x%x" % (HANDLE + 0x210))
            print("     x10 - HANDLE = 0x%x   x11 - HANDLE = 0x%x"
                  % (r["x10"] - HANDLE, r["x11"] - HANDLE))

    print("\nreplay with the .rodata coefficients, single stage, fresh state:")
    st = [0.0] * 6
    n = min(24, len(rows))
    exact = 0
    for i in range(n):
        r = rows[i]
        # the buffer value at x7 before the update is what the filter consumed;
        # recover it from y and the state to check consistency instead
        p, q, rr = st[1], st[4], st[5]
        t_in = p * C["d15"]
        v = rr * C["d9"] + q * C["d10"] + (p + t_in) * C["d11"]
        print("  n=%-3d state_before p=%+.6g q=%+.6g r=%+.6g" % (i, p, q, rr))
        break
    print("  (full replay needs the input sequence; see close3 replay below)")


if __name__ == "__main__":
    main(int(sys.argv[1]) if len(sys.argv) > 1 else 128,
         int(sys.argv[2]) if len(sys.argv) > 2 else 4)