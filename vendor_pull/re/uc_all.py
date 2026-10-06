"""Dump every stage x channel x sample tuple so the state ownership is readable
directly instead of being guessed.

Per iteration the loop body only *uses* the state pointers, never modifies them,
so at the store hook (0x1a2e4) all twelve are still live:

    channel 0 (x28 == 0, taken via 0x1a25c -> 0x1a2a0):
        x17=+0x90  x16=+0x98  x0=+0xa0  x2=+0xa8  x1=+0xb0  x3=+0xb8
    channel 1 (x28 != 0):
        x11=+0x210 x10=+0x218 x12=+0x220 x14=+0x228 x13=+0x230 x15=+0x238

Hooks:
    0x1a254  before `ldr d0,[x7]`  -> [x7] is still the raw ring value
    0x1a25c  after `fmul d0,d0,d14` -> d0 = u
    0x1a2e4  before `str d0,[x7]`  -> d0 = y, state pointers still live
"""
import struct
import sys

from unicorn import Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED
from unicorn.arm64_const import *

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
SO = "vendor_pull/lib64/libfiioaudio.so"
HANDLE = 0x30000000
STACK, INPUT, TLS = 0x38000000, 0x36000000, 0x39000000

CH0 = ["x17", "x16", "x0", "x2", "x1", "x3"]
CH1 = ["x11", "x10", "x12", "x14", "x13", "x15"]
R = dict(x0=UC_ARM64_REG_X0, x1=UC_ARM64_REG_X1, x2=UC_ARM64_REG_X2, x3=UC_ARM64_REG_X3,
         x10=UC_ARM64_REG_X10, x11=UC_ARM64_REG_X11, x12=UC_ARM64_REG_X12,
         x13=UC_ARM64_REG_X13, x14=UC_ARM64_REG_X14, x15=UC_ARM64_REG_X15,
         x16=UC_ARM64_REG_X16, x17=UC_ARM64_REG_X17)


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


def main(frames=128, arg6=4, cap=4):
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

    cur = {"x8": None, "x28": None, "x7": None, "raw": None}
    rows = []

    def dbl(u, r):
        return struct.unpack("<d", struct.pack("<Q", u.reg_read(r)))[0]

    def state(u):
        out = {}
        for nm in CH0 + CH1:
            try:
                out[nm] = struct.unpack("<d", bytes(u.mem_read(u.reg_read(R[nm]), 8)))[0]
            except Exception:
                out[nm] = None
        return out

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

    def h_stage(u, a, s, _):          # 0x1a210
        cur["x8"] = u.reg_read(UC_ARM64_REG_X8)
        cur["x28"] = u.reg_read(UC_ARM64_REG_X28)
        cur["x3base"] = u.reg_read(UC_ARM64_REG_X3)

    def h_read(u, a, s, _):           # 0x1a254
        cur["x7"] = u.reg_read(UC_ARM64_REG_X7)
        cur["x4"] = u.reg_read(UC_ARM64_REG_X4)
        try:
            cur["raw"] = struct.unpack("<d", bytes(u.mem_read(cur["x7"], 8)))[0]
        except Exception:
            cur["raw"] = None

    def h_u(u, a, s, _):              # 0x1a25c
        cur["u"] = dbl(u, UC_ARM64_REG_D0)

    def h_store(u, a, s, _):          # 0x1a2e4
        rows.append(dict(x8=cur.get("x8"), x28=cur.get("x28"),
                         idx=(cur.get("x4", 0) - HANDLE) // 8 - 0xA03A0 // 8,
                         raw=cur.get("raw"), u=cur.get("u"), y=dbl(u, UC_ARM64_REG_D0),
                         x7=cur.get("x7"), st=state(u)))

    for addr, fn in ((0x19dc0, h_tpidr), (0x1e040, h_memcpy), (0x1a210, h_stage),
                     (0x1a254, h_read), (0x1a25c, h_u), (0x1a2e4, h_store)):
        uc.hook_add(UC_HOOK_CODE, fn, begin=addr, end=addr)

    def unm(u, ac, addr, size, v, _):
        u.emu_stop()
        return False
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, unm)
    uc.emu_start(0x19d90, 0x1a314, count=40_000_000)

    print("total biquad iterations captured: %d" % len(rows))
    print("\nchannel 0 state pointers (offsets from handle): %s"
          % ["%s=+0x%x" % (n, 0) for n in CH0])
    seen = set()
    for r in rows:
        key = (r["x28"], r["x8"])
        if key in seen:
            continue
        seen.add(key)
        print("  ch=%s stage x8=%s  x7-h=0x%x" % (r["x28"], r["x8"], r["x7"] - HANDLE))
    print()
    hdr = "%4s %3s %5s %8s %14s %14s | %-13s %-13s %-13s" % (
        "n", "ch", "x8", "idx", "raw", "y", "st[+0x90/-0xb8]", "st[+0x98/-0xb0]", "st[+0xb0/-0x238]")
    print(hdr)
    for r in rows:
        if r["idx"] >= cap:
            continue
        if r["x28"] == 0:
            a, c, e = r["st"]["x17"], r["st"]["x16"], r["st"]["x1"]
        else:
            a, c, e = r["st"]["x11"], r["st"]["x10"], r["st"]["x13"]
        print("%4d %3s %5s %8s %14.6g %14.9g | %-13.6g %-13.6g %-13.6g"
              % (r["idx"], r["x28"], r["x8"], "", r["raw"] or 0.0, r["y"], a, c, e))
        if r["idx"] == cap - 1 and r["x8"] == 4:
            break
    return uc, rows


if __name__ == "__main__":
    main(int(sys.argv[1]) if len(sys.argv) > 1 else 128,
         int(sys.argv[2]) if len(sys.argv) > 2 else 4)