"""w2 sweep: find the real gate that lets w3=32 reach the input loop 0x19fec.

REVERSE_ENGINEERING.md sec.79.4: with w3=32 and a tiny w2 the callee never
reaches 0x19fec.  Rather than guess the threshold, bisect it.

For every w2 the script reports whether 0x19fec was hit and which branch
instructions were executed on the way, plus w2/w3/x20/x21 at each probe.
"""
import struct
import sys

from unicorn import (Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE,
                     UC_HOOK_MEM_UNMAPPED, UcError)
from unicorn.arm64_const import *

SO = r"H:\ALL_TO_DSD\vendor_pull\lib64\libfiioaudio.so"
H, HS = 0x20000000, 0x400000
ST, STS = 0x30000000, 0x200000
IN, INS = 0x28000000, 0x400000
FN, FNEND = 0x19d90, 0x1a320
W3 = 32

PROBES = [0x19e48, 0x19e4c, 0x19e54, 0x19e60, 0x19e78, 0x19e8c, 0x19ea0,
          0x19ea8, 0x19eb4, 0x19eb8, 0x19ebc, 0x19ec0, 0x19ec4, 0x19f8c,
          0x19f90, 0x19f94, 0x19fa0, 0x19fa4, 0x19fcc, 0x19fec, 0x1a004,
          0x1a018, 0x1a01c, 0x1a024, 0x1a028, 0x1a86c, 0x1a960]
LOOP = {0x19fec, 0x1a004, 0x1a018, 0x1a01c, 0x1a024}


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
    return d


def trial(w2, verbose=False):
    uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
    load_elf(uc)
    for a, s in ((H, HS), (ST, STS), (IN, INS)):
        uc.mem_map(a, s)
    uc.mem_write(0x1f410, struct.pack("<Q", H))
    # distinct sentinel per int32 so any mis-stride is visible
    n32 = w2 // 4
    buf = bytearray()
    for k in range(n32):
        v = 0x01000000 + k
        buf += struct.pack("<i", v)
    uc.mem_write(IN, bytes(buf))

    sp = ST + STS - 0x400
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X29, sp + 0x170)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)
    uc.reg_write(UC_ARM64_REG_X0, IN)
    uc.reg_write(UC_ARM64_REG_X1, 0)
    uc.reg_write(UC_ARM64_REG_X2, w2)
    uc.reg_write(UC_ARM64_REG_X3, W3)
    uc.reg_write(UC_ARM64_REG_X4, 0)
    uc.reg_write(UC_ARM64_REG_X5, 0)
    uc.reg_write(UC_ARM64_REG_X6, 0)
    uc.reg_write(UC_ARM64_REG_X7, 0)
    uc.reg_write(UC_ARM64_REG_PC, FN)

    seen = []
    hits = {0: 0, 0: 0}
    state = {"loop": 0, "addrs": [], "stop": False}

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
        # external helper (memcpy / abort / stack_chk): emulate minimal
        x0 = u.reg_read(UC_ARM64_REG_X0)
        x1 = u.reg_read(UC_ARM64_REG_X1)
        x2 = u.reg_read(UC_ARM64_REG_X2)
        if 0 < x2 <= (1 << 20):
            try:
                src = bytes(u.mem_read(x1, x2))
                u.mem_write(x0, src)
                u.reg_write(UC_ARM64_REG_X0, x0)
            except Exception:
                pass
        u.reg_write(UC_ARM64_REG_PC, u.reg_read(UC_ARM64_REG_LR))

    def h_probe(u, a, s, _):
        seen.append((a, u.reg_read(UC_ARM64_REG_W2), u.reg_read(UC_ARM64_REG_W3),
                     u.reg_read(UC_ARM64_REG_X20), u.reg_read(UC_ARM64_REG_X21)))
        if a == 0x19fec:
            state["loop"] += 1
            if state["loop"] <= 3:
                state["addrs"].append(u.reg_read(UC_ARM64_REG_X21))
            if state["loop"] >= 2:
                state["stop"] = True
                u.emu_stop()

    def h_un(u, acc, addr, sz, val, _):
        state["stop"] = True
        u.emu_stop()
        return False

    for a in PROBES:
        uc.hook_add(UC_HOOK_CODE, h_probe, begin=a, end=a)
    uc.hook_add(UC_HOOK_CODE, h_tpidr, begin=0x19dc0, end=0x19dc0)
    for a in (0x1e040, 0x1daf0, 0x1dba0, 0x1dbf0, 0x1dca0, 0x1dc10, 0x1dc30,
              0x1db60, 0x1db70, 0x1db90):
        uc.hook_add(UC_HOOK_CODE, h_ext, begin=a, end=a)
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, h_un)

    err = ""
    try:
        uc.emu_start(FN, FNEND, count=2_000_000)
    except UcError as e:
        err = str(e)
    if verbose:
        print("   path:", " -> ".join("%#x" % a for a, _, _, _, _ in seen))
        for (a, w2r, w3r, x20, x21) in seen:
            print("     %#-9x w2=%-6d w3=%-4d x20=%#x x21=%#x (x21-IN=%d)"
                  % (a, w2r, w3r, x20, x21, x21 - IN))
    return state["loop"], state["addrs"], seen, err


if __name__ == "__main__":
    print("w3 = %d, sweeping w2" % W3)
    print("%8s %8s  %s" % ("w2", "loop?", "note"))
    good = None
    for w2 in (32, 64, 128, 256, 512, 1024, 2048, 4096):
        loop, addrs, seen, err = trial(w2)
        note = ""
        if loop:
            steps = [addrs[i + 1] - addrs[i] for i in range(len(addrs) - 1)]
            note = "x21 steps %s" % steps
            if good is None:
                good = w2
        elif seen:
            note = "stopped after %s" % " -> ".join("%#x" % a for a, _, _, _, _ in seen[-3:])
        print("%8d %8s  %s" % (w2, "YES" if loop else "no", note))
    if good:
        print("\nbisect between %d and %d" % (good // 2, good))
        lo, hi = good // 2, good
        while lo + 1 < hi:
            mid = (lo + hi) // 2
            loop, _, _, _ = trial(mid)
            print("  w2=%-6d %s" % (mid, "HIT" if loop else "miss"))
            if loop:
                hi = mid
            else:
                lo = mid
        print("threshold: w2 >= %d  (w3=%d)" % (hi, W3))
        print("\n--- detail at w2=%d ---" % hi)
        trial(hi, verbose=True)
