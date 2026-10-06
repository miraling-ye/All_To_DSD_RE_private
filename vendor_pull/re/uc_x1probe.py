"""What is x1 = x20+0xC0005A?

Run the real caller to 0x1305c (authentic x3/x6/x7), then override only the
buffer/length arguments with test buffers and let it execute.  Snapshot four
regions before/after and attribute every write to a PC:

  A = x0 region   (x20+0x400000)
  B = x1 region   (x20+0xC0005A)      <- the mystery
  C = h+0x203A0   (quantiser input table)
  D = h+0x1203A0  (output byte stream)
"""
import struct
import sys
from collections import defaultdict

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\vendor_pull\re")
from uc_quant import build, HANDLE, STACK, TLS  # noqa: E402
from unicorn import (UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED,  # noqa: E402
                     UC_HOOK_MEM_WRITE)
from unicorn.arm64_const import *  # noqa: E402

CTX = 0x34000000
SET = CTX + 0x200000
ENTRY = 0x12e80
CALL = 0x1305c
XR = {n: UC_ARM64_REG_X0 + n for n in range(31)}

REGIONS = [
    ("A x0 = x20+0x400000", CTX + 0x400000, 0x8000),
    ("B x1 = x20+0xC0005A", CTX + 0xC0005A, 0x8000),
    ("C h+0x203A0 (in)", HANDLE + 0x203A0, 0x10000),
    ("D h+0x1203A0 (out)", HANDLE + 0x1203A0, 0x10000),
]
SPAN_LO = min(r[1] for r in REGIONS)
SPAN_HI = max(r[1] + r[2] for r in REGIONS)


def which(a):
    for n, base, sz in REGIONS:
        if base <= a < base + sz:
            return n
    return None


def run(mode=2, nframes=32, stop_pc=0x1a14c):
    uc = build()
    try:
        uc.mem_map(CTX, 0x1000000)
    except Exception:
        pass
    sp = STACK + 0x200000 - 0x2000
    uc.mem_write(sp, bytes(0x2000))
    uc.mem_write(sp + 0x90, struct.pack("<Q", CTX + 0x800000))
    st = bytearray(0x1000)
    struct.pack_into("<I", st, 0x5C, 0x11111111)
    struct.pack_into("<I", st, 0x68, mode)
    struct.pack_into("<I", st, 0x70, 1)
    uc.mem_write(SET, bytes(st))
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X20, CTX)
    uc.reg_write(UC_ARM64_REG_X23, SET)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)

    # seed region A with a real ramp so the converter has something to chew on
    nb = nframes * 6
    seed = bytearray(0x8000)
    for i in range(nframes):
        w = (i + 1) * 256
        seed[i * 6] = (w >> 8) & 0xFF
        seed[i * 6 + 1] = (w >> 16) & 0xFF
        seed[i * 6 + 2] = (w >> 24) & 0xFF
        seed[i * 6 + 5] = 0x80
    uc.mem_write(CTX + 0x400000, bytes(seed))

    before = {}
    for name, base, sz in REGIONS:
        before[name] = bytes(uc.mem_read(base, sz))

    writes = defaultdict(lambda: [0, None, None])

    def on_write(u, access, addr, size, value, _):
        n = which(addr)
        if n is None:
            return
        pc = u.reg_read(UC_ARM64_REG_PC)
        e = writes[(n, pc)]
        e[0] += 1
        e[1] = addr if e[1] is None else min(e[1], addr)
        e[2] = addr + size if e[2] is None else max(e[2], addr + size)
    uc.hook_add(UC_HOOK_MEM_WRITE, on_write, begin=SPAN_LO, end=SPAN_HI)

    auth = {}
    did = {"call": False}

    def h_memset(u, a, s, _):
        u.reg_write(UC_ARM64_REG_PC, u.reg_read(UC_ARM64_REG_LR))

    def h_call(u, a, s, _):
        did["call"] = True
        for n in range(31):
            auth["x%d" % n] = u.reg_read(XR[n])
        # keep the authentic x3/x6/x7; substitute only buffers + length
        u.reg_write(UC_ARM64_REG_X0, CTX + 0x400000)
        u.reg_write(UC_ARM64_REG_X1, CTX + 0xC0005A)
        u.reg_write(UC_ARM64_REG_X2, nb)

    def h_plt(u, a, s, _):
        # 0x1dcd0 is the PLT stub for get_pcm2dsd_data; it jumps through the GOT,
        # which we never relocated.  Redirect straight to the real body.
        u.reg_write(UC_ARM64_REG_PC, 0x19d90)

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
    for a, f in ((0x1e060, h_memset), (CALL, h_call), (0x19dc0, h_tpidr),
                 (0x1dcd0, h_plt)):
        uc.hook_add(UC_HOOK_CODE, f, begin=a, end=a)

    def unm(u, ac, addr, size, v, _):
        u.emu_stop()
        return False
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, unm)
    try:
        uc.emu_start(ENTRY, stop_pc, count=400_000_000)
    except Exception as e:
        print("  emu: %s (pc=0x%x)" % (e, uc.reg_read(UC_ARM64_REG_PC)))
    return auth, did["call"], before, uc, writes


if __name__ == "__main__":
    mode = int(sys.argv[1]) if len(sys.argv) > 1 else 2
    auth, hit, before, uc, writes = run(mode=mode)
    print("reached 0x1305c: %s   final pc=0x%x" % (hit, uc.reg_read(UC_ARM64_REG_PC)))
    if hit:
        print("authentic: x0=0x%x x1=0x%x x2=%d x3=%d x6=%d x7=%d"
              % (auth["x0"], auth["x1"], auth["x2"], auth["x3"],
                 auth["x6"], auth["x7"]))
    print()
    print("%-22s %10s %10s" % ("region", "bytes diff", "changed?"))
    for name, base, sz in REGIONS:
        after = bytes(uc.mem_read(base, sz))
        d = sum(1 for a, b in zip(before[name], after) if a != b)
        print("%-22s %10d %10s" % (name, d, "YES" if d else "no"))
    print()
    print("writes by (region, PC):")
    for (name, pc) in sorted(writes, key=lambda k: (k[0], k[1])):
        n, lo, hi = writes[(name, pc)]
        print("  %-22s pc=0x%06x  n=%-6d  0x%06x..0x%06x"
              % (name, pc, n, lo, hi))