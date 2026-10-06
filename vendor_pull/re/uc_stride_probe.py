"""What exactly is the 24-of-32 selection?

Dump the source address of every quantiser input load (0x1a3dc ldr d7,[x8] for
shaper 1; x8 is the walking pointer) and print the offset sequence, so we can
tell contiguous / strided / phase-dependent apart.
"""
import struct
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\vendor_pull\re")
from uc_quant import build, HANDLE, INPUT, STACK, TLS  # noqa: E402
from unicorn import (UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED,  # noqa: E402
                     UC_HOOK_MEM_WRITE)
from unicorn.arm64_const import *  # noqa: E402

HOOKS = {1: 0x1a3dc, 2: 0x1a548}       # ldr d7,[x8] / ldr d5,[x8]
TBL = HANDLE + 0x203A0


def run(frames=8, x3=32, shaper=1, arg6=None, stop_pc=0x1a14c):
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
                 (UC_ARM64_REG_X3, x3), (UC_ARM64_REG_X5, 1),
                 (UC_ARM64_REG_X6, shaper),
                 (UC_ARM64_REG_X7, shaper if arg6 is None else arg6)):
        uc.reg_write(r, v)

    seq = []
    nout = {"n": 0}

    def h(u, a, s, _):
        seq.append((u.reg_read(UC_ARM64_REG_X8),
                    u.reg_read(UC_ARM64_REG_X10)))
    uc.hook_add(UC_HOOK_CODE, h, begin=HOOKS[shaper], end=HOOKS[shaper])

    def hw(u, access, addr, size, value, _):
        if size == 1:
            nout["n"] += 1
    uc.hook_add(UC_HOOK_MEM_WRITE, hw, begin=HANDLE + 0x1203A0,
               end=HANDLE + 0x1203A0 + 0x40000)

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
    return seq, nout["n"], uc.reg_read(UC_ARM64_REG_PC)


if __name__ == "__main__":
    frames = 8
    for x3 in (32, 24):
        seq, nout, pc = run(frames=frames, x3=x3, shaper=1)
        print("=" * 78)
        print("x3=%d  hook loads=%d  out_bytes=%d  finalPC=0x%x"
              % (x3, len(seq), nout, pc))
        offs = [(a - TBL) // 8 for a, _ in seq]
        xs = sorted({x for _, x in seq})
        print("=" * 78)
        print("x3=%d   quantiser input loads: %d  (%.2f per frame)"
              % (x3, len(seq), len(seq) / frames))
        print("  x10 (state base) values: %s"
              % [hex(x - HANDLE) for x in xs])
        print("  first 40 offsets into h+0x203A0:")
        print("   ", offs[:40])
        d = [(offs[i + 1] - offs[i]) for i in range(len(offs) - 1)]
        uniq = sorted(set(d))
        print("  stride histogram: %s" % {s: d.count(s) for s in uniq})
        print("  -> %s" % ("CONTIGUOUS" if uniq == [1] else
                           "STRIDED" if len(uniq) == 1 else "IRREGULAR"))
        if len(offs) > 1:
            print("  resets: %s" % [i for i in range(1, len(offs))
                                   if offs[i] < offs[i - 1]][:8])