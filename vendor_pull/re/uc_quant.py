"""Capture the quantiser sample by sample and reproduce it bit-exactly.

State: handle+0x10 (channel 0) / handle+0x50 (channel 1), 8 doubles.
Slots 0..4 shift; slot 5 is re-read and written straight back (0x1a414/0x1a41c),
so it stays constant for the whole inner loop.

Per output sample (0x1a388 - 0x1a430), following the actual register order:

    ldp d0,d1,[x10]        d0=s0  d1=s1
    ldp d3,d5,[x10,#0x10]  d3=s2  d5=s3
    ldp d1,d6,[x10,#0x20]  d1=s4  d6=s5

    v: fmul  s0*A0 ; fmadd s1*A1 ; s2*A2 ; s3*A3 ; s4*A4 ; tbl*d8 ; s5*A5
    u: fmul  s0*B0 ; fmadd s1*B1 ; s2*B2 ; s3*B3 ; s4*B4 ; s5*B5
    utot = (u + v) + q          bit = (v >= 0)      q = (v<0) ? +1 : -1
    s0 <- utot, s1<-s0, s2<-s1, s3<-s2, s4<-s3 ; slot5 unchanged
    x8 += 8
"""
import struct
import sys

from unicorn import Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED
from unicorn.arm64_const import *

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
SO = "vendor_pull/lib64/libfiioaudio.so"
HANDLE = 0x30000000
STACK, INPUT, TLS = 0x38000000, 0x36000000, 0x39000000

TAPS = {
    "A0": 0x7f48, "A1": 0x7f50, "A2": 0x7f78, "A3": 0x8010, "A4": 0x7f58, "A5": 0x7ec0,
    "B0": 0x7e50, "B1": 0x7ff8, "B2": 0x8018, "B3": 0x7fb8, "B4": 0x7e58, "B5": 0x7e80,
    "d9": 0x7e90, "d10": 0x7eb8, "d11": 0x7f30, "d12": 0x7fe0,
    "d13": 0x7f70, "d14": 0x7ee0, "d15": 0x7ee8,
}


def load_doubles(addrs):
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
    return {k: rd(a) for k, a in addrs.items()}


C = load_doubles(TAPS)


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


def run(frames=128, arg6=4, shaper=1, cap=40, stop_pc=0x1a14c):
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
    ctx = {"ch": None, "x8": None}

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

    def h_ch(u, a, s, _):                 # 0x1a388 quantiser entry
        ctx["ch"] = u.reg_read(UC_ARM64_REG_X28)
        ctx["x10"] = u.reg_read(UC_ARM64_REG_X10)
        ctx["x8"] = u.reg_read(UC_ARM64_REG_X8)
        try:
            st = struct.unpack("<8d", bytes(u.mem_read(ctx["x10"], 64)))
        except Exception:
            st = (None,) * 8
        rows.append(dict(ch=ctx["ch"], s=list(st), x8=ctx["x8"],
                         d8=dbl(u, UC_ARM64_REG_D8), tbl=None,
                         v=None, u=None, bit=None, q=None, s0new=None))

    def h_tbl(u, a, s, _):                # 0x1a3dc before ldr d7,[x8]
        if rows:
            try:
                rows[-1]["tbl"] = struct.unpack("<d", bytes(u.mem_read(u.reg_read(UC_ARM64_REG_X8), 8)))[0]
            except Exception:
                rows[-1]["tbl"] = None

    def h_v(u, a, s, _):                  # 0x1a3f4 before fcmp d2,#0 -> d2 = v
        if rows:
            rows[-1]["v"] = dbl(u, UC_ARM64_REG_D2)

    def h_bit(u, a, s, _):                 # 0x1a420 before str d0,[x10]
        if rows:
            rows[-1]["u"] = dbl(u, UC_ARM64_REG_D0)
            try:
                rows[-1]["s0new"] = struct.unpack("<d", bytes(u.mem_read(ctx["x10"], 8)))[0]
            except Exception:
                rows[-1]["s0new"] = None

    for addr, fn in ((0x19dc0, h_tpidr), (0x1e040, h_memcpy), (0x1a388, h_ch),
                     (0x1a3dc, h_tbl), (0x1a3f4, h_v), (0x1a420, h_bit)):
        uc.hook_add(UC_HOOK_CODE, fn, begin=addr, end=addr)

    def unm(u, ac, addr, size, v, _):
        u.emu_stop()
        return False
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, unm)
    uc.emu_start(0x19d90, stop_pc, count=200_000_000)
    return uc, rows


if __name__ == "__main__":
    frames = int(sys.argv[1]) if len(sys.argv) > 1 else 128
    arg6 = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    uc, rows = run(frames=frames, arg6=arg6)
    print("quantiser samples captured: %d" % len(rows))
    if not rows:
        print("none - stopped at pc=0x%x" % uc.reg_read(UC_ARM64_REG_PC))
        raise SystemExit(1)
    print("channels seen: %s   d8 values: %s"
          % (sorted({r["ch"] for r in rows}), sorted({r["d8"] for r in rows})))
    print("state slot5 (should be constant): %s" % sorted({r["s"][5] for r in rows}))
    print()
    print("%4s %3s %10s %24s %24s %4s %24s"
          % ("n", "ch", "x8-h", "s0", "tbl", "bit", "v"))
    for i, r in enumerate(rows[:24]):
        print("%4d %3s %10s %24.17g %24.17g %4s %24.17g"
              % (i, r["ch"], hex(r["x8"] - HANDLE), r["s"][0],
                 r["tbl"] if r["tbl"] is not None else float("nan"),
                 "", r["v"] if r["v"] is not None else float("nan")))