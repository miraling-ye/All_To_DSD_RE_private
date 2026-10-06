"""Measure the interpolator's DC gain so the input can be normalised.

Feeds a constant PCM value and reads the settled tbl value at the quantiser
input, giving gain = tbl / pcm.
"""
import struct
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import uc_quant

PCM = 256 * 1000000          # arbitrary DC magnitude


def main(frames=512, arg6=4):
    uc = uc_quant.build()
    nb = frames * 6
    b = bytearray(nb)
    w = PCM
    for i in range(frames):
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

    got = {}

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

    n = [0]

    def h_tbl(u, a, s, _):
        try:
            got[n[0]] = struct.unpack("<d", bytes(u.mem_read(u.reg_read(uc_quant.UC_ARM64_REG_X8), 8)))[0]
        except Exception:
            pass
        n[0] += 1

    for addr, fn in ((0x19dc0, h_tpidr), (0x1e040, h_memcpy), (0x1a3dc, h_tbl)):
        uc.hook_add(uc_quant.UC_HOOK_CODE, fn, begin=addr, end=addr)

    def unm(u, ac, addr, size, v, _):
        u.emu_stop()
        return False
    uc.hook_add(uc_quant.UC_HOOK_MEM_UNMAPPED, unm)
    uc.emu_start(0x19d90, 0x1a14c, count=400_000_000)

    print("PCM DC magnitude = %d   (24-bit left justified, so scvtf sees %d)" % (PCM, PCM))
    for i in (1, 2, 3, 10, 100, 500, 1000, 2000, 4000):
        if i in got:
            print("   tbl[%5d] = %-22.12g   gain = %.6e" % (i, got[i], got[i] / PCM))
    if 4000 in got:
        g = got[4000] / PCM
        print("\nDC gain of the whole interpolator: %.9e" % g)
        print("=> for tbl*d8 ~ 1 with d8 = 12,  PCM should be ~ %.6g" % (1.0 / (12.0 * g)))


if __name__ == "__main__":
    main()