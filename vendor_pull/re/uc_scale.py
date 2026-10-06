"""Find the input scale at which the quantiser loop settles.

The 24-bit path has no scaling (scvtf of the left-justified value), so the caller
must deliver PCM at a specific magnitude.  Feed a DC step of magnitude A and see
whether the 5-tap state settles or runs away.
"""
import struct
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import uc_quant


def run_dc(mag, frames=256, arg6=4, ch0_only=True):
    uc = uc_quant.build()
    nb = frames * 6
    b = bytearray(nb)
    for i in range(frames):
        w = int(mag)
        b[i * 6] = (w >> 8) & 0xFF
        b[i * 6 + 1] = (w >> 16) & 0xFF
        b[i * 6 + 2] = (w >> 24) & 0xFF
        b[i * 6 + 3] = b[i * 6 + 4] = 0
        b[i * 6 + 5] = 0x80
    uc.mem_write(uc_quant.INPUT, bytes(b))
    sp = uc_quant.STACK + 0x200000 - 0x800
    uc.reg_write(uc_quant.UC_ARM64_REG_SP, sp)
    uc.reg_write(uc_quant.UC_ARM64_REG_X29, sp + 0x170)
    uc.reg_write(uc_quant.UC_ARM64_REG_LR, 0x1f000)
    for r, v in ((uc_quant.UC_ARM64_REG_X0, uc_quant.INPUT),
                 (uc_quant.UC_ARM64_REG_X2, nb),
                 (uc_quant.UC_ARM64_REG_X3, 0x18),
                 (uc_quant.UC_ARM64_REG_X5, 1),
                 (uc_quant.UC_ARM64_REG_X6, 1),
                 (uc_quant.UC_ARM64_REG_X7, arg6)):
        uc.reg_write(r, v)

    st = {"max": 0.0, "n": 0, "last": [], "tblmax": 0.0, "vmax": 0.0, "bits": []}

    def dbl(u, r):
        return struct.unpack("<d", struct.pack("<Q", u.reg_read(r)))[0]

    def h_tpidr(u, a, s, _):
        u.mem_write(uc_quant.TLS + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DEC0DE))
        u.reg_write(uc_quant.UC_ARM64_REG_X10, 0xC0DEC0DEC0DEC0DE)
        u.reg_write(uc_quant.UC_ARM64_REG_PC, a + 4)
        u.reg_write(14, uc_quant.TLS)

    def h_memcpy(u, a, s, _):
        x0, x1, x2 = (u.reg_read(r) for r in (uc_quant.UC_ARM64_REG_X0,
                                              uc_quant.UC_ARM64_REG_X1,
                                              uc_quant.UC_ARM64_REG_X2))
        u.mem_write(x0, bytes(u.mem_read(x1, x2)))
        u.reg_write(uc_quant.UC_ARM64_REG_X0, x0)
        u.reg_write(uc_quant.UC_ARM64_REG_PC, u.reg_read(uc_quant.UC_ARM64_REG_LR))

    def h_ch(u, a, s, _):
        st["n"] += 1

    def h_v(u, a, s, _):
        v = dbl(u, uc_quant.UC_ARM64_REG_D2)
        if abs(v) > st["vmax"]:
            st["vmax"] = abs(v)

    def h_bit(u, a, s, _):
        if st["n"] > 8:
            x10 = u.reg_read(uc_quant.UC_ARM64_REG_X10)
            s0 = struct.unpack("<d", bytes(u.mem_read(x10, 8)))[0]
            if abs(s0) > st["max"]:
                st["max"] = abs(s0)
            st["last"].append(s0)
            if len(st["last"]) > 6:
                st["last"].pop(0)

    for addr, fn in ((0x19dc0, h_tpidr), (0x1e040, h_memcpy),
                     (0x1a388, h_ch), (0x1a3f4, h_v), (0x1a420, h_bit)):
        uc.hook_add(uc_quant.UC_HOOK_CODE, fn, begin=addr, end=addr)

    def unm(u, ac, addr, size, v, _):
        u.emu_stop()
        return False
    uc.hook_add(uc_quant.UC_HOOK_MEM_UNMAPPED, unm)
    uc.emu_start(0x19d90, 0x1a14c, count=200_000_000)
    return st


if __name__ == "__main__":
    print("%14s %12s %12s  %s" % ("PCM magnitude", "max|s0|", "max|v|", "last s0"))
    for mag in (256, 2560, 25600, 256000, 2560000, 25600000, 256000000,
                0x7FFFFF00):
        st = run_dc(mag)
        tail = " ".join("%+.4g" % v for v in st["last"][-4:])
        print("%14d %12.4g %12.4g  %s" % (mag, st["max"], st["vmax"], tail))