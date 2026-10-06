"""G_input measurement on the REAL w3=32 input path (vectorised branch 0x1a86c).

sec.80: with the real caller layout (x0 = handle+0x400000, above the output
buffer at handle+0x103a0) the callee takes the VECTORISED input loop at
0x1a86c, not the scalar one at 0x19fec.  Both use the same F1/F2/F3 chain:

    ld2 {v0.2s,v1.2s}, [x20], #16     16 B = 2 stereo int32 frames
    __int2d(R) ; __int2d(L)
    F2(d_R, q1) ; F2(d_L, q1) ; F3 -> d0

This script reads d0 at each F3 exit together with the source int32 so that
G_input = d0 / int32 can be tabulated over extreme values.
"""
import struct
import sys

from unicorn import (Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE,
                     UC_HOOK_MEM_UNMAPPED, UcError)
from unicorn.arm64_const import *

SO = r"H:\ALL_TO_DSD\vendor_pull\lib64\libfiioaudio.so"
H, HS = 0x20000000, 0x800000
ST, STS = 0x30000000, 0x200000
FN, FNEND = 0x19d90, 0x1a320

# probes along the vectorised path
P_IN = 0x1a88c        # ld2  [x20], #16
P_R = 0x1a890         # mov  w0, v0.s[1]
P_F1R = 0x1a89c
P_F1L = 0x1a8b0
P_F2R = 0x1a8b8
P_F2L = 0x1a8c8
P_F3 = 0x1a8cc        # bl 0x1d888
P_AFTER = 0x1a8d0     # first instruction after F3 returns
P_VEC = 0x1a86c
PROBES = [P_VEC, P_IN, P_R, P_F1R, P_F1L, P_F2R, P_F2L, P_F3, P_AFTER]


def d0of(u):
    return struct.unpack("<d", struct.pack("<Q", u.reg_read(UC_ARM64_REG_D0)))[0]


def q0of(u):
    v = u.reg_read(UC_ARM64_REG_Q0)
    return struct.unpack("<2d", struct.pack("<2Q", v & 0xFFFFFFFFFFFFFFFF,
                                            v >> 64))


def load_elf(uc):
    d = open(SO, "rb").read()
    e_phoff, = struct.unpack_from("<Q", d, 0x20)
    e_phentsize, e_phnum = struct.unpack_from("<HH", d, 0x36)
    for i in range(e_phnum):
        o = e_phoff + i * e_phentsize
        pt, = struct.unpack_from("<I", d, o)
        po, pv, _pa, pf, pm, _al = struct.unpack_from("<QQQQQQ", d, o + 8)
        if pt != 1:
            continue
        b = pv & ~0xFFF
        sz = ((pv + pm - b) + 0xFFF) & ~0xFFF
        try:
            uc.mem_map(b, sz)
        except Exception:
            pass
        if pf:
            uc.mem_write(pv, d[po:po + pf])


def run(vals, w3=32, frames=None):
    """vals: list of int32 for the LEFT channel; R channel = 0."""
    uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
    load_elf(uc)
    for a, s in ((H, HS), (ST, STS)):
        uc.mem_map(a, s)
    uc.mem_write(0x1f410, struct.pack("<Q", H))
    # real caller layout: x0 = handle + 0x400000
    base = H + 0x400000
    n = len(vals) * 8   # int32 L + int32 R per frame
    if n < 8:
        vals = vals + [0] * (2 - len(vals))
        n = len(vals) * 8   # int32 L + int32 R per frame
    buf = bytearray()
    for v in vals:
        buf += struct.pack("<i", v & 0xFFFFFFFF if v >= 0 else v)
        buf += struct.pack("<i", 0)
    uc.mem_write(base, bytes(buf))

    sp = ST + STS - 0x400
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X29, sp + 0x170)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)
    uc.reg_write(UC_ARM64_REG_X0, base)
    uc.reg_write(UC_ARM64_REG_X1, H + 0xC0005A)
    uc.reg_write(UC_ARM64_REG_X2, n)
    uc.reg_write(UC_ARM64_REG_X3, w3)
    uc.reg_write(UC_ARM64_REG_X4, 0)
    uc.reg_write(UC_ARM64_REG_X5, 0)
    uc.reg_write(UC_ARM64_REG_X6, 0)
    uc.reg_write(UC_ARM64_REG_X7, 0)
    uc.reg_write(UC_ARM64_REG_PC, FN)

    rec = []
    st = {"n": 0, "stop": False}

    def h_tpidr(u, a, s, _):
        t = 0x38000000
        try:
            u.mem_map(t, 0x1000)
        except Exception:
            pass
        u.mem_write(t + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DEC0DE))
        u.reg_write(UC_ARM64_REG_X10, 0xC0DEC0DEC0DEC0DE)
        u.reg_write(14, t)
        u.reg_write(UC_ARM64_REG_PC, a + 4)

    def h_ext(u, a, s, _):
        x0, x1, x2 = (u.reg_read(UC_ARM64_REG_X0), u.reg_read(UC_ARM64_REG_X1),
                      u.reg_read(UC_ARM64_REG_X2))
        if 0 < x2 <= (1 << 20):
            try:
                u.mem_write(x0, bytes(u.mem_read(x1, x2)))
            except Exception:
                pass
        u.reg_write(UC_ARM64_REG_PC, u.reg_read(UC_ARM64_REG_LR))

    def h_probe(u, a, s, _):
        w0 = u.reg_read(UC_ARM64_REG_W0)
        x20 = u.reg_read(UC_ARM64_REG_X20)
        off = x20 - base
        src = None
        try:
            src = struct.unpack("<2i", bytes(u.mem_read(x20, 8)))
        except Exception:
            pass
        rec.append((a, off, w0, d0of(u), q0of(u), src))
        if a == P_AFTER:
            st["n"] += 1
            if st["n"] >= frames:
                st["stop"] = True
                u.emu_stop()

    def h_un(u, acc, addr, sz, val, _):
        print("  UNMAPPED access type=%d addr=%#x sz=%d pc=%#x"
              % (acc, addr, sz, u.reg_read(UC_ARM64_REG_PC)))
        st["stop"] = True
        u.emu_stop()
        return False

    for a in PROBES:
        uc.hook_add(UC_HOOK_CODE, h_probe, begin=a, end=a)
    uc.hook_add(UC_HOOK_CODE, h_tpidr, begin=0x19dc0, end=0x19dc0)
    for a in (0x1e040, 0x1daf0, 0x1dba0, 0x1dbf0, 0x1dca0, 0x1dc10,
              0x1dc30, 0x1db60, 0x1db70, 0x1db90):
        uc.hook_add(UC_HOOK_CODE, h_ext, begin=a, end=a)
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, h_un)
    try:
        uc.emu_start(FN, FNEND, count=8_000_000)
    except UcError as e:
        return rec, "%s at pc=%#x x20=%#x w2=%d w24=%d" % (
            e, uc.reg_read(UC_ARM64_REG_PC), uc.reg_read(UC_ARM64_REG_X20),
            uc.reg_read(UC_ARM64_REG_W2), uc.reg_read(UC_ARM64_REG_W24))
    return rec, None


if __name__ == "__main__":
    VALS = [1, -1, 0x10000, -0x10000, 0x1000000, -0x1000000,
            0x7fffffff, -0x7fffffff, 2, 1024]
    rec, err = run(VALS, frames=6)
    print("events: %d  err=%s" % (len(rec), err))
    nm = {P_VEC: "VEC-ENTER", P_IN: "ld2 load", P_R: "w0=v0.s[1] (R)",
          P_F1R: "F1(R)", P_F1L: "F1(L)", P_F2R: "F2(R)", P_F2L: "F2(L)",
          P_F3: "F3 call", P_AFTER: "after F3  <<<"}
    print("%-12s %6s %12s %24s %26s" % ("probe", "off", "w0", "d0", "q0"))
    for (a, off, w0, d, q, src) in rec[:60]:
        extra = ""
        if src:
            extra = "  src=(%d,%d)" % src
        print("%-12s %6d %12d %24.17g %26s%s"
              % (nm.get(a, hex(a)), off, w0, d,
                 "(%.9g, %.9g)" % q, extra))
