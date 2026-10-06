"""Second pass: use a distinctive PCM input so the expansion mapping is readable.

Observed so far:
    memcpy(h+0xa3a0, h+0x3a0, 8*(frames>>1))
    x23 = 0xa3a0  (0x1a034 mov w23,#0x3a0 + 0x1a038 movk #0xa<<16)
    str xzr,[x11]        -> h+0x203a8 + 16k
    stur d0,[x11,#-8]    -> h+0x203a0 + 16k, value = [x12 + x23] = h+0xa3a0 + 8*x10
    outer x8 = 0..4, inner x10 while threshold[x8] > x10

So table[16k] = h+0xa3a0[8*x10] and table[16k+8] = 0.  Feeding PCM[k] = k makes the
index mapping directly readable.
"""
import struct
import sys

from unicorn import Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED
from unicorn.arm64_const import *

SO = "vendor_pull/lib64/libfiioaudio.so"
HANDLE = 0x20000000
STACK = 0x30000000
INPUT = 0x28000000

HOOK_STR0 = 0x1a1e0
HOOK_STR1 = 0x1a1e4
HOOK_MEMCPY = 0x1e040
HOOK_TPIDR = 0x19dc0
HOOK_AFTER_RESEED = 0x1a1a0     # right after memcpy, before the expansion
HOOK_EXPAND_TOP = 0x1a1a8       # one threshold finished


def build_uc():
    uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
    d = open(SO, "rb").read()
    e_phoff, = struct.unpack_from("<Q", d, 0x20)
    e_ps, e_pn = struct.unpack_from("<HH", d, 0x36)
    for i in range(e_pn):
        o = e_phoff + i * e_ps
        if struct.unpack_from("<I", d, o)[0] != 1:
            continue
        off, va, _pa, fsz, msz, _al = struct.unpack_from("<QQQQQQ", d, o + 8)
        base = va & ~0xFFF
        size = ((va + msz - base) + 0xFFF) & ~0xFFF
        try:
            uc.mem_map(base, size)
        except Exception:
            pass
        if fsz:
            uc.mem_write(va, d[off:off + fsz])
    uc.mem_map(HANDLE, 0x600000)
    uc.mem_map(STACK, 0x200000)
    uc.mem_map(INPUT, 0x400000)
    uc.mem_write(0x1f410, struct.pack("<Q", HANDLE))
    return uc


def run(frames=128, arg6=4, shaper=1, nframes_pcm=None):
    uc = build_uc()
    nbytes = frames * 6
    buf = bytearray(nbytes)
    # The 24-bit path builds w11 = b0<<8 | b1<<16 | b2<<24 and does scvtf(w11), i.e.
    # the sample is 24-bit LEFT-justified: the smallest non-zero value is 256.
    # So encode channel 0 as 256*(k+1) -> b0 = k+1, and channel 1 as -256*(k+1).
    for i in range(frames):
        w = (i + 1) * 256
        buf[i * 6 + 0] = (w >> 8) & 0xFF
        buf[i * 6 + 1] = (w >> 16) & 0xFF
        buf[i * 6 + 2] = (w >> 24) & 0xFF
        buf[i * 6 + 3] = 0
        buf[i * 6 + 4] = 0
        buf[i * 6 + 5] = 0x80
    uc.mem_write(INPUT, bytes(buf))

    sp = STACK + 0x200000 - 0x800
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X29, sp + 0x170)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)
    uc.reg_write(UC_ARM64_REG_X0, INPUT)
    uc.reg_write(UC_ARM64_REG_X2, nbytes)
    uc.reg_write(UC_ARM64_REG_X3, 0x18)
    uc.reg_write(UC_ARM64_REG_X5, 1)
    uc.reg_write(UC_ARM64_REG_X6, shaper)
    uc.reg_write(UC_ARM64_REG_X7, arg6)

    ev = {"writes": [], "thresholds": None, "memcpy": None, "outer": [], "tpidr": 0}

    def h_tpidr(u, a, s, _):
        tls = 0x38000000
        try:
            u.mem_map(tls, 0x1000)
        except Exception:
            pass
        u.mem_write(tls + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DEC0DE))
        u.reg_write(UC_ARM64_REG_X10, 0xC0DEC0DEC0DEC0DE)
        u.reg_write(UC_ARM64_REG_PC, a + 4)
        u.reg_write(14, tls)
        ev["tpidr"] += 1

    def h_memcpy(u, a, s, _):
        x0, x1, x2 = (u.reg_read(r) for r in
                      (UC_ARM64_REG_X0, UC_ARM64_REG_X1, UC_ARM64_REG_X2))
        src = bytes(u.mem_read(x1, x2))
        u.mem_write(x0, src)
        ev["memcpy"] = (x0, x1, x2)
        u.reg_write(UC_ARM64_REG_X0, x0)
        u.reg_write(UC_ARM64_REG_PC, u.reg_read(UC_ARM64_REG_LR))

    def h_after(u, a, s, _):
        ev["thresholds"] = list(struct.unpack("<5d", bytes(u.mem_read(HANDLE + 0x1403a0, 40))))
        ev["outer"].append(("start", u.reg_read(UC_ARM64_REG_X8)))

    def h_zero(u, a, s, _):
        x11 = u.reg_read(UC_ARM64_REG_X11)
        ev["writes"].append((x11, 0, 0, u.reg_read(UC_ARM64_REG_X10),
                             u.reg_read(UC_ARM64_REG_X8)))

    def h_dbl(u, a, s, _):
        x11 = u.reg_read(UC_ARM64_REG_X11)
        raw = u.reg_read(UC_ARM64_REG_D0)
        d0 = struct.unpack("<d", struct.pack("<Q", raw))[0]
        ev["writes"].append((x11 - 8, raw, d0, u.reg_read(UC_ARM64_REG_X10),
                             u.reg_read(UC_ARM64_REG_X8)))

    def h_top(u, a, s, _):
        ev["outer"].append(("x8", u.reg_read(UC_ARM64_REG_X8),
                            u.reg_read(UC_ARM64_REG_X10)))

    def h_unmapped(u, ac, addr, size, val, _):
        ev.setdefault("unmapped", (ac, addr, u.reg_read(UC_ARM64_REG_PC)))
        u.emu_stop()
        return False

    for addr, fn in ((HOOK_TPIDR, h_tpidr), (HOOK_MEMCPY, h_memcpy),
                     (HOOK_AFTER_RESEED, h_after), (HOOK_STR0, h_zero),
                     (HOOK_STR1, h_dbl), (HOOK_EXPAND_TOP, h_top)):
        uc.hook_add(UC_HOOK_CODE, fn, begin=addr, end=addr)
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, h_unmapped)

    try:
        uc.emu_start(0x19d90, 0x1a208, count=40_000_000)
    except Exception as e:
        ev.setdefault("err", "%s pc=0x%x" % (e, uc.reg_read(UC_ARM64_REG_PC)))
    return uc, ev


if __name__ == "__main__":
    frames = int(sys.argv[1]) if len(sys.argv) > 1 else 128
    arg6 = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    uc, ev = run(frames=frames, arg6=arg6)
    print("frames(arg2/3)=%d arg6=%d   pc=0x%x  %s"
          % (frames, arg6, uc.reg_read(UC_ARM64_REG_PC), ev.get("err", "")))
    if ev["memcpy"]:
        print("memcpy: dst=%s src=%s len=%s" % tuple(hex(v) for v in ev["memcpy"]))
    else:
        print("memcpy: none")
    print("thresholds h+0x143a0 = %s" % ev["thresholds"])
    print("outer loop marks: %s" % (ev["outer"][:12],))
    print("writes: %d" % len(ev["writes"]))

    pcm = list(struct.unpack("<%dd" % (ev["memcpy"][2] // 8),
                             bytes(uc.mem_read(ev["memcpy"][0], ev["memcpy"][2]))))
    print("\nfirst 8 PCM doubles in h+0xa3a0: %s" % ["%.1f" % v for v in pcm[:8]])

    print("\nfirst 24 writes  (dst_off  raw                 double        srcx10 x8)")
    for dst, raw, d0, x10, x8 in ev["writes"][:24]:
        print("  h+0x%-7x 0x%016x %+14.1f   %-6d %d"
              % (dst - HANDLE, raw, d0, x10, x8))

    tbl = struct.unpack("<48d", bytes(uc.mem_read(HANDLE + 0x203a0, 384)))
    print("\ntable h+0x203a0 first 48 doubles:")
    for r in range(6):
        print("   [%2d] %s" % (r * 8, " ".join("%9.1f" % v for v in tbl[r * 8:r * 8 + 8])))

    # index map: for each non-zero table slot, which PCM index does it equal?
    big = struct.unpack("<%dd" % 4096, bytes(uc.mem_read(HANDLE + 0x203a0, 32768)))
    print("\nindex map (table slot -> pcm index), first 40 non-zero:")
    shown = 0
    for ti, v in enumerate(big):
        if v == 0.0:
            continue
        try:
            pi = pcm.index(v)
        except ValueError:
            pi = None
        print("   table[%4d] = %10.1f  -> pcm[%s]" % (ti, v, pi))
        shown += 1
        if shown >= 40:
            break