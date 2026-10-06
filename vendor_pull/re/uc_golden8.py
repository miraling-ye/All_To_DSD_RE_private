"""GOLDEN EXPERIMENT: what does get_pcm2dsd_data (0x19d90) actually read?

Motivation (REVERSE_ENGINEERING.md sec.77.5).  Two independent facts are in
tension:

  runtime : get_player_buffer_size: mode PCMTODSD hwFrameSize 4 hwChannel 2
            -> 8 bytes per stereo frame (int32 L + int32 R)
  callee  : 0x19ed8..0x19f08 reads 3 bytes per channel and does x20 += 6

Before hunting for an 8->6 packer anywhere, prove what the callee does when
fed REAL HAL semantics (int32 stereo, 8 B/frame).  The first judgement is NOT
"does the output length look right" -- it is WHICH BYTES each load actually
fetches, so every byte gets a unique sentinel value.

Real call contract (sec.27.1 / sec.46.1, re-confirmed on device sec.72/74):
    w3 = 32, mode = 0, arg6 = 0   (x6 = x7 = GPC+0x68 = 0)

Input: 4 stereo frames, 8 B/frame, 32 bytes total (== w3, the neat minimum).
"""
import struct
import sys

from unicorn import (Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE,
                     UC_HOOK_MEM_UNMAPPED, UcError)
from unicorn.arm64_const import *
from capstone import Cs, CS_ARCH_ARM64, CS_MODE_ARM

SO = "vendor_pull/lib64/libfiioaudio.so"
HANDLE, HANDLESZ = 0x20000000, 0x400000
STACK, STACKSZ = 0x30000000, 0x200000
INPUT, INPUTSZ = 0x28000000, 0x400000
FN = 0x19d90
FN_END = 0x1a320
HOOK_TPIDR = 0x19dc0
HOOK_MEMCPY = 0x1e040

# every load in the input loop, plus the scvtf that consumes them
WATCH = [0x19ed8, 0x19edc, 0x19ee0, 0x19ee4, 0x19ee8, 0x19eec, 0x19ef0,
         0x19ef4, 0x19ef8, 0x19efc, 0x19f00, 0x19f04, 0x19f08, 0x19f0c,
         0x19f10, 0x19f14, 0x19f18, 0x19f1c, 0x19f20]

SENTINEL = [
    (0x01020304, 0x05060708),   # frame 0
    (0x11121314, 0x15161718),   # frame 1
    (0x21222324, 0x25262728),   # frame 2
    (0x31323334, 0x35363738),   # frame 3
]

cs = Cs(CS_ARCH_ARM64, CS_MODE_ARM)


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


def main():
    uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
    load_elf(uc)
    uc.mem_map(HANDLE, HANDLESZ)
    uc.mem_map(STACK, STACKSZ)
    uc.mem_map(INPUT, INPUTSZ)
    uc.mem_write(0x1f410, struct.pack("<Q", HANDLE))

    # ---- REAL HAL SEMANTICS: int32 stereo, 8 bytes per frame ----------------
    nframes = len(SENTINEL)
    buf = bytearray()
    for l, r in SENTINEL:
        buf += struct.pack("<i", l if l < 0x80000000 else l - (1 << 32))
        buf += struct.pack("<i", r if r < 0x80000000 else r - (1 << 32))
    n = len(buf)
    uc.mem_write(INPUT, bytes(buf))

    print("input buffer: %d bytes = %d frames x 8 B/frame (int32 stereo)"
          % (n, nframes))
    for i, (l, r) in enumerate(SENTINEL):
        print("   frame %d: L=0x%08x  R=0x%08x" % (i, l, r))
    print("byte map:")
    for k in range(0, n, 4):
        v, = struct.unpack_from("<I", buf, k)
        print("   [%2d] 0x%02x %02x %02x %02x -> 0x%08x" %
              (k, buf[k], buf[k + 1], buf[k + 2], buf[k + 3], v))
    print("   n(w2) = %d   w3 = 32   x6/x7 = 0 (mode 0, arg6 0 -> d8=16)" % n)

    sp = STACK + STACKSZ - 0x400
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X29, sp + 0x170)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)
    uc.reg_write(UC_ARM64_REG_X0, INPUT)
    uc.reg_write(UC_ARM64_REG_X1, 0)             # unused on this path
    uc.reg_write(UC_ARM64_REG_X2, n)
    uc.reg_write(UC_ARM64_REG_X3, 32)            # real value
    uc.reg_write(UC_ARM64_REG_X4, 0)
    uc.reg_write(UC_ARM64_REG_X5, 0)             # dsd_level, live path value
    uc.reg_write(UC_ARM64_REG_X6, 0)             # mode
    uc.reg_write(UC_ARM64_REG_X7, 0)             # arg6
    uc.reg_write(UC_ARM64_REG_PC, FN)

    trace = []
    stop = {"v": False}

    def hexreg(uc_):
        return {k: uc_.reg_read(getattr(unicorn.arm64_const, k))
                for k in ("UC_ARM64_REG_W11", "UC_ARM64_REG_W12", "UC_ARM64_REG_W13",
                          "UC_ARM64_REG_X20", "UC_ARM64_REG_X8", "UC_ARM64_REG_X9")}

    def h_tpidr(uc_, addr, size, _):
        tls = 0x38000000
        try:
            uc_.mem_map(tls, 0x1000)
        except Exception:
            pass
        uc_.mem_write(tls + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DEC0DE))
        uc_.reg_write(UC_ARM64_REG_X10, 0xC0DEC0DEC0DEC0DE)
        uc_.reg_write(14, tls)
        uc_.reg_write(UC_ARM64_REG_PC, addr + 4)

    def h_memcpy(uc_, addr, size, _):
        x0 = uc_.reg_read(UC_ARM64_REG_X0)
        x1 = uc_.reg_read(UC_ARM64_REG_X1)
        x2 = uc_.reg_read(UC_ARM64_REG_X2)
        src = bytes(uc_.mem_read(x1, min(x2, 65536)))
        uc_.mem_write(x0, src[:x2])
        uc_.reg_write(UC_ARM64_REG_PC, uc_.reg_read(UC_ARM64_REG_LR))

    def h_watch(uc_, addr, size, _):
        r = hexreg(uc_)
        d0 = struct.unpack("<d", struct.pack("<Q", uc_.reg_read(UC_ARM64_REG_D0)))[0]
        w11 = r["UC_ARM64_REG_W11"]
        off = r["UC_ARM64_REG_X20"] - INPUT
        insn = next(cs.disasm(bytes(uc_.mem_read(addr, 4)), addr), None)
        txt = "%s %s" % (insn.mnemonic, insn.op_str) if insn else "?"
        trace.append((addr, txt, off, w11, r["UC_ARM64_REG_W12"],
                      r["UC_ARM64_REG_W13"], d0))
        if addr == 0x19f20 and len(trace) > 400:
            stop["v"] = True
            uc_.emu_stop()

    def h_unmapped(uc_, access, address, size, value, _):
        print("  UNMAPPED type=%d addr=0x%x pc=0x%x"
              % (access, address, uc_.reg_read(UC_ARM64_REG_PC)))
        stop["v"] = True
        uc_.emu_stop()
        return False

    uc.hook_add(UC_HOOK_CODE, h_tpidr, begin=HOOK_TPIDR, end=HOOK_TPIDR)
    uc.hook_add(UC_HOOK_CODE, h_memcpy, begin=HOOK_MEMCPY, end=HOOK_MEMCPY)
    for a in WATCH:
        uc.hook_add(UC_HOOK_CODE, h_watch, begin=a, end=a)
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, h_unmapped)

    try:
        uc.emu_start(FN, FN_END, count=60_000_000)
    except UcError as e:
        print("  emu stopped: %s (pc=0x%x)" % (e, uc.reg_read(UC_ARM64_REG_PC)))

    print("\n=== input-loop trace (first 40 events) ===")
    print("%-9s %-34s %6s %12s %10s %10s %14s"
          % ("pc", "instruction", "x20-IN", "w11", "w12", "w13", "d0(scvtf)"))
    seen_scv = 0
    for (a, txt, off, w11, w12, w13, d0) in trace[:40]:
        mark = ""
        if a == 0x19ef4:
            mark = "   <-- scvtf ch0"
            seen_scv += 1
        elif a == 0x19f1c:
            mark = "   <-- scvtf ch1"
            seen_scv += 1
        print("%#x %-34s %6d %#012x %#010x %#010x %14.1f%s"
              % (a, txt, off, w11, w12, w13, d0, mark))
    print("\ntotal scvtf conversions observed: %d" % seen_scv)
    print("expected for %d frames x 2 ch:      %d" % (nframes, nframes * 2))


if __name__ == "__main__":
    main()
