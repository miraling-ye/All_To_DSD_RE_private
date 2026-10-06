"""What does x3 actually control?

The authentic register file at 0x1305c has x3 = 32; the old harness passed 24,
and BOTH produced 32 output bytes per input frame.  So x3 is not obviously the
output oversampling ratio.  Sweep it (and x1) and watch the output byte rate and
the per-stage loop counts.
"""
import struct
import sys
from collections import Counter

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\vendor_pull\re")
from uc_quant import build, HANDLE, INPUT, STACK, TLS  # noqa: E402
from unicorn import UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED, UC_HOOK_MEM_WRITE  # noqa: E402
from unicorn.arm64_const import *  # noqa: E402

OUT = HANDLE + 0x1203A0
SPAN = 0x40000


def run(frames=8, arg6=2, shaper=2, x3=32, set_x1=False, stop_pc=0x1a14c):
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
    args = {UC_ARM64_REG_X0: INPUT, UC_ARM64_REG_X2: nb,
            UC_ARM64_REG_X3: x3, UC_ARM64_REG_X5: 1,
            UC_ARM64_REG_X6: shaper, UC_ARM64_REG_X7: arg6}
    if set_x1:
        args[UC_ARM64_REG_X1] = HANDLE + 0xC00000
    for r, v in args.items():
        uc.reg_write(r, v)

    n = {"bits": 0}
    vals = Counter()

    def on_write(u, access, addr, size, value, _):
        if size == 1:
            n["bits"] += 1
            vals[value & 0xFF] += 1
    uc.hook_add(UC_HOOK_MEM_WRITE, on_write, begin=OUT, end=OUT + SPAN)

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
    uc.hook_add(UC_HOOK_CODE, h_memcpy, begin=0x1e040, end=0x1e040)
    uc.hook_add(UC_HOOK_CODE, h_tpidr, begin=0x19dc0, end=0x19dc0)

    def unm(u, ac, addr, size, v, _):
        u.emu_stop()
        return False
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, unm)
    try:
        uc.emu_start(0x19d90, stop_pc, count=400_000_000)
    except Exception:
        pass
    return n["bits"], vals


if __name__ == "__main__":
    frames = 8
    print("frames = %d" % frames)
    print("%6s %8s %14s %10s" % ("x3", "bytes/frame", "bits/frame", "distinct"))
    for x3 in (8, 16, 24, 32, 48, 64, 128):
        c, v = run(frames=frames, x3=x3)
        print("%6d %12.2f %14.1f %10d" % (x3, c / frames, c / frames * 8, len(v)))
    print()
    print("with x1 set to a real pointer (h+0xC00000):")
    for x3 in (24, 32):
        c, v = run(frames=frames, x3=x3, set_x1=True)
        print("%6d %12.2f %14.1f %10d" % (x3, c / frames, c / frames * 8, len(v)))