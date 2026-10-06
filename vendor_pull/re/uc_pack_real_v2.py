"""uc_pack_real_v2: reuse the VERIFIED uc_harness setup verbatim, change only
the input branch to the real w3=32 one.

Rationale (sec.81.2 / sec.82): uc_harness.py converges with ZERO handle
initialisation beyond mem_map + *(0x1f410)=HANDLE, so the non-convergence seen
at w3=32 cannot be "wrong handle state" that the old harness was fixing.  The
only difference is w3 (and the input layout that goes with it).  This script
therefore runs BOTH configurations through identical code and dumps the full
state at first entry to 0x1a250 to identify which w3-derived value differs.

Kept identical to uc_harness: load_elf, HANDLE/STACK/INPUT mapping, stack
canary hook, memcpy hook, LR trap.
Changed: w3 (24 -> 32), input bytes (6-byte record -> int32 stereo 8 B/frame).

Hard breakpoints: 0x1a1b4 (threshold), 0x1a1d4 (tbl write loop),
0x1a250 (FIR), 0x1a6cc (NEON packer).
"""
import struct
import sys

from unicorn import (Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE,
                     UC_HOOK_MEM_UNMAPPED, UcError)
from unicorn.arm64_const import *

SO = r"H:\ALL_TO_DSD\vendor_pull\lib64\libfiioaudio.so"
HANDLE, HANDLESZ = 0x20000000, 0x1000000   # must cover 0xC0005A (packer output) 
STACK, STACKSZ = 0x30000000, 0x200000
INPUT, INPUTSZ = 0x20000000 + 0x400000, 0x400000   # real caller: handle+0x400000
FN = 0x19d90
FN_END_GUARD = 0x1a9c0   # must be past the 0x1a6cc packer (was 0x1a320 = truncation bug)
HOOK_TPIDR = 0x19dc0
HOOK_MEMCPY = 0x1e040

BP_THRESH = 0x1a1b4
BP_TBL = 0x1a1d4
BP_FIR = 0x1a250
BP_PACK = 0x1a6cc
BP_STORE = 0x1a7dc

SENT = [(0x01020304, 0x05060708), (0x11121314, 0x15161718),
        (0x21222324, 0x25262728), (0x31323334, 0x35363738)]


def load_elf(uc):
    d = open(SO, "rb").read()
    e_phoff, = struct.unpack_from("<Q", d, 0x20)
    e_phentsize, e_phnum = struct.unpack_from("<HH", d, 0x36)
    for i in range(e_phnum):
        o = e_phoff + i * e_phentsize
        p_type, = struct.unpack_from("<I", d, o)
        p_offset, p_vaddr, _pa, p_filesz, p_memsz, _al = struct.unpack_from("<QQQQQQ", d, o + 8)
        if p_type != 1:
            continue
        base = p_vaddr & ~0xFFF
        size = ((p_vaddr + p_memsz - base) + 0xFFF) & ~0xFFF
        try:
            uc.mem_map(base, size)
        except Exception:
            pass
        if p_filesz:
            uc.mem_write(p_vaddr, d[p_offset:p_offset + p_filesz])


def make_input(w3, nframes):
    if w3 == 0x18:                       # original synthetic branch
        buf = bytearray()
        for i in range(nframes):
            v = 0x10
            buf += bytes([(v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF]) * 2
        return bytes(buf)
    buf = bytearray()                    # real int32 stereo, 8 B/frame
    for k in range(nframes):
        l, r = SENT[k % len(SENT)]
        l = (l + k * 0x11111111) & 0x7FFFFFFF
        r = (r + k * 0x22222222) & 0x7FFFFFFF
        buf += struct.pack("<ii", l - (1 << 31) if l >= (1 << 30) else l,
                           r - (1 << 31) if r >= (1 << 30) else r)
    return bytes(buf)


def run(w3, nframes=512, arg6=0, mode=0, budget=40_000_000):
    uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
    load_elf(uc)
    uc.mem_map(HANDLE, HANDLESZ)
    uc.mem_map(STACK, STACKSZ)
    try:
        uc.mem_map(INPUT, INPUTSZ)
    except Exception:
        pass
    uc.mem_write(0x1f410, struct.pack("<Q", HANDLE))

    buf = make_input(w3, nframes)
    uc.mem_write(INPUT, buf)
    n = len(buf)

    sp = STACK + STACKSZ - 0x400
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X29, sp + 0x170)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)
    uc.reg_write(UC_ARM64_REG_X0, INPUT)
    uc.reg_write(UC_ARM64_REG_X1, HANDLE + 0xC0005A)
    uc.reg_write(UC_ARM64_REG_X2, n)
    uc.reg_write(UC_ARM64_REG_X3, w3)
    uc.reg_write(UC_ARM64_REG_X4, 0)
    uc.reg_write(UC_ARM64_REG_X5, 0)
    uc.reg_write(UC_ARM64_REG_X6, mode)
    uc.reg_write(UC_ARM64_REG_X7, arg6)
    uc.reg_write(UC_ARM64_REG_PC, FN)

    st = {"thr": 0, "tbl": 0, "fir": 0, "pack": 0, "store": 0,
          "snap": None, "stop": False}

    def h_tpidr(u, a, s, _):
        tls = 0x38000000
        try:
            u.mem_map(tls, 0x1000)
        except Exception:
            pass
        u.mem_write(tls + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DEC0DE))
        u.reg_write(UC_ARM64_REG_X10, 0xC0DEC0DEC0DEC0DE)
        u.reg_write(14, tls)
        u.reg_write(UC_ARM64_REG_PC, a + 4)

    def h_cp(u, a, s, _):
        x0 = u.reg_read(UC_ARM64_REG_X0)
        x1 = u.reg_read(UC_ARM64_REG_X1)
        x2 = u.reg_read(UC_ARM64_REG_X2)
        try:
            u.mem_write(x0, bytes(u.mem_read(x1, min(x2, 1 << 20))))
        except Exception:
            pass
        u.reg_write(UC_ARM64_REG_PC, u.reg_read(UC_ARM64_REG_LR))

    def R(u, r):
        return u.reg_read(r)

    def h_thr(u, a, s, _):
        st["thr"] += 1

    def h_tbl(u, a, s, _):
        st["tbl"] += 1

    last = {"pc": 0, "prev": 0}
    def h_track(u, a, s, _):
        last["prev"] = last["pc"]; last["pc"] = a
    def h_fir(u, a, s, _):
        st["fir"] += 1
        if st["snap"] is None:
            st["snap"] = dict(
                x8=R(u, UC_ARM64_REG_X8), x10=R(u, UC_ARM64_REG_X10),
                x16=R(u, UC_ARM64_REG_X16), x20=R(u, UC_ARM64_REG_X20),
                x25=R(u, UC_ARM64_REG_X25), x28=R(u, UC_ARM64_REG_X28),
                w2=R(u, UC_ARM64_REG_W2), w3=R(u, UC_ARM64_REG_W3),
                w8=R(u, UC_ARM64_REG_W8), w24=R(u, UC_ARM64_REG_W24),
                w26=R(u, UC_ARM64_REG_W26),
                thr=bytes(u.mem_read(HANDLE + 0x143a0, 40)),
                tbl=bytes(u.mem_read(HANDLE + 0x203a0, 64)),
                a3a0=bytes(u.mem_read(HANDLE + 0xa3a0, 64)),
            )

    def h_pack(u, a, s, _):
        st["pack"] += 1
        if st["pack"] == 1:
            st["x11"] = R(u, UC_ARM64_REG_X11)

    def h_store(u, a, s, _):
        st["store"] += 1
        if st["store"] <= 3:
            st.setdefault("x13s", []).append(R(u, UC_ARM64_REG_X13))

    def h_un(u, acc, addr, sz, val, _):
        st["stop"] = True
        u.emu_stop()
        return False

    uc.hook_add(UC_HOOK_CODE, h_tpidr, begin=HOOK_TPIDR, end=HOOK_TPIDR)
    uc.hook_add(UC_HOOK_CODE, h_cp, begin=HOOK_MEMCPY, end=HOOK_MEMCPY)
    for a in (0x1daf0, 0x1dba0, 0x1dbf0, 0x1dca0, 0x1dc10, 0x1dc30,
              0x1db60, 0x1db70, 0x1db90, 0x1e060, 0x1e020):
        uc.hook_add(UC_HOOK_CODE, h_cp, begin=a, end=a)
    uc.hook_add(UC_HOOK_CODE, h_thr, begin=BP_THRESH, end=BP_THRESH)
    uc.hook_add(UC_HOOK_CODE, h_tbl, begin=BP_TBL, end=BP_TBL)
    uc.hook_add(UC_HOOK_CODE, h_fir, begin=BP_FIR, end=BP_FIR)
    uc.hook_add(UC_HOOK_CODE, h_pack, begin=BP_PACK, end=BP_PACK)
    uc.hook_add(UC_HOOK_CODE, h_store, begin=BP_STORE, end=BP_STORE)
    uc.hook_add(UC_HOOK_CODE, h_track, begin=0x19d90, end=0x1a980)
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, h_un)

    err = None
    try:
        uc.emu_start(FN, FN_END_GUARD, count=budget)
    except UcError as e:
        err = "%s pc=%#x" % (e, uc.reg_read(UC_ARM64_REG_PC))
    st["last"] = (last["prev"], last["pc"])
    return uc, st, err, n


def report(tag, uc, st, err, n):
    print("=== %s  (w2=%d) ===" % (tag, n))
    print("  err=%s" % err)
    print("  0x1a1b4 threshold hits = %d" % st["thr"])
    print("  0x1a1d4 tbl-write hits = %d" % st["tbl"])
    print("  0x1a250 FIR hits       = %d" % st["fir"])
    print("  0x1a6cc PACKER hits    = %d" % st["pack"])
    print("  0x1a7dc store hits     = %d" % st["store"])
    print("  last two PCs (0x1a980 window) = %#x -> %#x" % st["last"])
    if "x13s" in st:
        print("  x13 (store target) = %s" % [hex(v) for v in st["x13s"]])
        print("  x13 - HANDLE      = %s" % [hex(v - HANDLE) for v in st["x13s"]])
    if "x11" in st:
        print("  packer x11 = %#x (A should be %#x) -> %s"
              % (st["x11"], HANDLE + 0x1203A0,
                 "MATCH" if st["x11"] == HANDLE + 0x1203A0 else "differs"))
    s = st["snap"]
    if s:
        print("  --- state at FIRST 0x1a250 ---")
        for k in ("w2", "w3", "w8", "w24", "w26", "x8", "x10", "x16", "x20",
                  "x25", "x28"):
            print("     %-4s = %s" % (k, hex(s[k]) if s[k] > 0xFFFF else s[k]))
        print("     h+0x143a0 thresholds: %s"
              % ["%.1f" % v for v in struct.unpack("<5d", s["thr"])])
        print("     h+0x203a0 tbl[0:4]  : %s"
              % ["%.6g" % v for v in struct.unpack("<4d", s["tbl"][:32])])
        print("     h+0xa3a0  [0:4]     : %s"
              % ["%.6g" % v for v in struct.unpack("<4d", s["a3a0"][:32])])
    for nm, off in (("A mid 0x1203A0", 0x1203A0), ("B mid 0x1303A0", 0x1303A0),
                    ("OUT 0xC0005A", 0xC0005A)):
        b = bytes(uc.mem_read(HANDLE + off, 64))
        ones = sum(bin(x).count("1") for x in b)
        print("  %-14s: %s" % (nm, " ".join("%02x" % x for x in b[:24])))
        print("                  ones=%d/%d  density=%.4f" % (ones, 8*len(b), ones/(8.0*len(b))))


if __name__ == "__main__":
    nf = int(sys.argv[1]) if len(sys.argv) > 1 else 512
    for w3 in (0x18, 0x20):
        uc, st, err, n = run(w3, nframes=nf)
        report("w3=%#x%s" % (w3, "  (synthetic, control)" if w3 == 0x18
                             else "  (REAL device path)"), uc, st, err, n)
        print()
