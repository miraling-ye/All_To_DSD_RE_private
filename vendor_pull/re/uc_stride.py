"""Measure the actual x7/x4/x9 address sequence per stage - the stride is the
only remaining unknown in the cascade."""
import struct
import sys

from unicorn import Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED
from unicorn.arm64_const import *

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
SO = "vendor_pull/lib64/libfiioaudio.so"
HANDLE = 0x30000000
STACK, INPUT, TLS = 0x38000000, 0x36000000, 0x39000000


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


def main(frames=128, arg6=4, per=6):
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
    st = {"x8": None, "x28": None}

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

    def h_stage(u, a, s, _):
        st["x8"] = u.reg_read(UC_ARM64_REG_X8)
        st["x28"] = u.reg_read(UC_ARM64_REG_X28)
        try:
            st.setdefault("snap", []).append(
                (u.reg_read(UC_ARM64_REG_X8), u.reg_read(UC_ARM64_REG_X28),
                 list(struct.unpack("<8d", bytes(u.mem_read(HANDLE + 0x203A0, 64))))))
        except Exception:
            pass

    def h_read(u, a, s, _):
        rows.append(dict(x8=st["x8"], x28=st["x28"],
                         x7=u.reg_read(UC_ARM64_REG_X7),
                         x4=u.reg_read(UC_ARM64_REG_X4),
                         x9=u.reg_read(UC_ARM64_REG_X9),
                         x3=u.reg_read(UC_ARM64_REG_X3)))

    def h_store(u, a, s, _):
        x7 = u.reg_read(UC_ARM64_REG_X7)
        raw = None
        for r in rows[::-1]:
            if r["x7"] == x7 and r.get("y") is None:
                raw = r.get("raw")
                break
        rows[-1]["y"] = dbl(u, UC_ARM64_REG_D0)
        try:
            rows[-1]["post"] = struct.unpack("<d", bytes(u.mem_read(x7, 8)))[0]
        except Exception:
            rows[-1]["post"] = None

    for addr, fn in ((0x19dc0, h_tpidr), (0x1e040, h_memcpy),
                     (0x1a210, h_stage), (0x1a254, h_read), (0x1a2e4, h_store)):
        uc.hook_add(UC_HOOK_CODE, fn, begin=addr, end=addr)

    def unm(u, ac, addr, size, v, _):
        u.emu_stop()
        return False
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, unm)
    uc.emu_start(0x19d90, 0x1a314, count=40_000_000)

    print("%4s %3s %5s %10s %10s %10s %8s %14s %14s"
          % ("i", "ch", "x8", "x7-h", "x4-h", "x9-h", "x3-h", "y", "post[x7]"))
    for i, r in enumerate(rows):
        if i >= per * 5:
            break
        print("%4d %3s %5s %10s %10s %10s %8s %14.9g %s"
              % (i, r["x28"], r["x8"], hex(r["x7"] - HANDLE), hex(r["x4"] - HANDLE),
                 hex(r["x9"] - HANDLE), hex(r["x3"] - HANDLE),
                 r.get("y", float("nan")), r.get("post")))
    print()
    for x8 in range(5):
        seq = [r["x7"] - HANDLE for r in rows if r["x8"] == x8][:per]
        print("stage x8=%d  x7 offsets: %s" % (x8, [hex(v) for v in seq]))
        if len(seq) > 1:
            print("            deltas:    %s" % [seq[i + 1] - seq[i] for i in range(len(seq) - 1)])

    print()
    print("h+0x203A0 first 8 doubles at the START of each stage:")
    for x8, x28, snap in st.get("snap", [])[:10]:
        print("  ch=%s x8=%s  %s" % (x28, x8, ["%.6g" % v for v in snap]))


if __name__ == "__main__":
    main()