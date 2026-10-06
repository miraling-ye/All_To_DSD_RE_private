"""Experiment 3: exactly how many OUTPUT BYTES per input frame, and what is in them.

The quantiser does `strb w11,[x21]` with x21 += 1 per sample, i.e. ONE BYTE per
1-bit sample.  If those bytes hold 0/1 there must be a later packing pass; if they
hold 0/0xff they are already the bitstream.  Either way the byte count per input
frame is a physical fact that can be compared against a real device DSF.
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
Q_SH1, Q_SH2 = 0x1a404, 0x1a588


def run(frames=16, arg6=4, shaper=1, stop_pc=0x1a14c):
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

    n = {"bits": 0}
    vals = Counter()
    addrs = []

    def on_write(u, access, addr, size, value, _):
        if size == 1:
            n["bits"] += 1
            vals[value & 0xFF] += 1
            addrs.append(addr)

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
    uc.emu_start(0x19d90, stop_pc, count=200_000_000)
    return n["bits"], vals, addrs


if __name__ == "__main__":
    for frames in (8, 16, 32):
        for shaper in (1, 2):
            cnt, vals, addrs = run(frames=frames, shaper=shaper)
            per_frame = cnt / frames
            span = (min(addrs), max(addrs)) if addrs else (0, 0)
            print("frames=%-3d shaper=%d  1-bit stores=%-6d  bytes/frame=%-6.1f  "
                  "bits/frame=%-7.1f  addr 0x%06x..0x%06x  values=%s"
                  % (frames, shaper, cnt, per_frame, per_frame * 8,
                     span[0], span[1], dict(vals)))
    print()
    print("=> if a real DSF carries 64 bits per 44.1 kHz frame and this function")
    print("   emits B bytes/frame, a packing or xN pass must exist downstream.")
    for bpf in (4, 8, 32):
        print("   %2d bytes/frame  ->  %3d bits/frame  ->  %d Hz at 44100"
              % (bpf, bpf * 8, bpf * 8 * 44100))