"""Unicorn harness for get_pcm2dsd_data (0x19d90) in libfiioaudio.so 1.1.1.

Goal: observe what actually reaches handle+0x203a0, which the quantiser reads at
0x1a3dc (`ldr d7,[x8]`, x8 += 8 per output sample).

Register / layout facts established by disassembly:
    x25 = *(0x1f410)                    global handle pointer
    [x29-0x80] = {handle+0x10, handle+0x50}   per-channel modulator state (8 doubles each)
    0x1a11c  x20 = fp-0x80               so `ldr x10,[x20, x28, lsl #3]` -> h+0x10 / h+0x50
    0x19ed8  24-bit path reads 6 bytes/frame from x0, pure integer ops, no calls
    0x1a19c  bl memcpy  (h+0xa3a0, stack[ch], 8*(frames>>1))
    0x1a1b4  threshold = h+0x143a0 + 8*x8,  x8 = 0..4
    0x1a1dc  src = h + x23 + 8*x10,  x23 = -0x10000  ->  h-0x10000, the coefficients
    0x1a1e0  str  xzr, [x11]             x11 starts at h+0x20000+0x3a8 = h+0x203a8
    0x1a1e4  stur d0,  [x11,#-8]         -> h+0x203a0, stride 16

Args (w3 = 0x18 selects the call-free 24-bit conversion path).
"""
import struct
import sys

from unicorn import Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED
from unicorn.arm64_const import (UC_ARM64_REG_X0, UC_ARM64_REG_X1, UC_ARM64_REG_X2,
                                 UC_ARM64_REG_X3, UC_ARM64_REG_X4, UC_ARM64_REG_X5,
                                 UC_ARM64_REG_X6, UC_ARM64_REG_X7, UC_ARM64_REG_X8,
                                 UC_ARM64_REG_X9, UC_ARM64_REG_X10, UC_ARM64_REG_X11,
                                 UC_ARM64_REG_X12, UC_ARM64_REG_X13, UC_ARM64_REG_X19,
                                 UC_ARM64_REG_X20, UC_ARM64_REG_X23, UC_ARM64_REG_X25,
                                 UC_ARM64_REG_X27, UC_ARM64_REG_X28, UC_ARM64_REG_X29,
                                 UC_ARM64_REG_SP, UC_ARM64_REG_PC, UC_ARM64_REG_LR,
                                 UC_ARM64_REG_D0, UC_ARM64_REG_D1)

SO = "vendor_pull/lib64/libfiioaudio.so"

HANDLE = 0x20000000          # our fake handle base
HANDLESZ = 0x400000
STACK = 0x30000000
STACKSZ = 0x200000
INPUT = 0x28000000           # caller's PCM buffer (arg0)
INPUTSZ = 0x400000

FN = 0x19d90
FN_END_GUARD = 0x1a320       # stop somewhere in the quantiser region
HOOK_STR0 = 0x1a1e0          # str  xzr, [x11]
HOOK_STR1 = 0x1a1e4          # stur d0,  [x11,#-8]
HOOK_MEMCPY = 0x1e040        # PLT stub -> memcpy
HOOK_TPIDR = 0x19dc0         # mrs x14, tpidr_el0
HOOK_EXPAND_END = 0x1a1a8    # top of the x8 loop, i.e. one threshold finished


def load_elf(uc):
    d = open(SO, "rb").read()
    e_phoff, = struct.unpack_from("<Q", d, 0x20)
    e_phentsize, e_phnum = struct.unpack_from("<HH", d, 0x36)
    for i in range(e_phnum):
        o = e_phoff + i * e_phentsize
        p_type, p_flags = struct.unpack_from("<II", d, o)
        p_offset, p_vaddr, _pa, p_filesz, p_memsz, _al = struct.unpack_from("<QQQQQQ", d, o + 8)
        if p_type != 1:
            continue
        base = p_vaddr & ~0xFFF
        end = p_vaddr + p_memsz
        size = ((end - base) + 0xFFF) & ~0xFFF
        try:
            uc.mem_map(base, size)
        except Exception:
            pass
        if p_filesz:
            uc.mem_write(p_vaddr, d[p_offset:p_offset + p_filesz])
        print("  LOAD vaddr=0x%x filesz=0x%x memsz=0x%x" % (p_vaddr, p_filesz, p_memsz))
    return d


def setup(uc, frames=64, arg6=4, shaper=1, pcm_val=0.5):
    uc.mem_map(HANDLE, HANDLESZ)
    uc.mem_map(STACK, STACKSZ)
    uc.mem_map(INPUT, INPUTSZ)

    # *(0x1f410) = handle
    uc.mem_write(0x1f410, struct.pack("<Q", HANDLE))

    # caller's 24-bit interleaved PCM: 6 bytes/frame (3 per channel)
    n = frames * 6
    buf = bytearray(n)
    v = int(pcm_val * 8388607)
    for i in range(frames):
        buf[i * 6 + 0] = (v >> 16) & 0xFF
        buf[i * 6 + 1] = (v >> 8) & 0xFF
        buf[i * 6 + 2] = v & 0xFF
        buf[i * 6 + 3] = (v >> 16) & 0xFF
        buf[i * 6 + 4] = (v >> 8) & 0xFF
        buf[i * 6 + 5] = v & 0xFF
    uc.mem_write(INPUT, bytes(buf))

    sp = STACK + STACKSZ - 0x400
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X29, sp + 0x170)   # frame pointer the prologue expects
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)       # return trap

    uc.reg_write(UC_ARM64_REG_X0, INPUT)         # arg0: PCM
    uc.reg_write(UC_ARM64_REG_X2, n)             # arg2: byte count
    uc.reg_write(UC_ARM64_REG_X3, 0x18)          # arg3: 24-bit -> no libc calls
    uc.reg_write(UC_ARM64_REG_X5, 1)             # arg4
    uc.reg_write(UC_ARM64_REG_X6, shaper)        # arg5 -> w26 shaper id
    uc.reg_write(UC_ARM64_REG_X7, arg6)          # arg6 -> w19 = 16 - arg6 -> d8
    uc.reg_write(UC_ARM64_REG_PC, FN)
    return n


def run(frames=64, arg6=4, shaper=1, limit=20_000_000):
    uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
    print("loading ELF")
    load_elf(uc)
    n = setup(uc, frames=frames, arg6=arg6, shaper=shaper)

    writes = []
    state = {"memcpy": [], "expansions": 0, "done": False, "tpidr": False}

    def h_tpidr(uc_, addr, size, _):
        state["tpidr"] = True
        # emulate: x14 = TLS base, x10 = *(x14+0x28) (stack canary)
        tls = 0x38000000
        try:
            uc_.mem_map(tls, 0x1000)
        except Exception:
            pass
        uc_.mem_write(tls + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DEC0DE))
        uc_.reg_write(UC_ARM64_REG_X10, 0xC0DEC0DEC0DEC0DE)
        # x14 is written by the instruction itself; patch by advancing past it
        uc_.reg_write(UC_ARM64_REG_PC, addr + 4)
        uc_.reg_write(14, tls)   # x14

    def h_memcpy(uc_, addr, size, _):
        x0 = uc_.reg_read(UC_ARM64_REG_X0)
        x1 = uc_.reg_read(UC_ARM64_REG_X1)
        x2 = uc_.reg_read(UC_ARM64_REG_X2)
        src = bytes(uc_.mem_read(x1, min(x2, 4096)))
        state["memcpy"].append((x0, x1, x2, src))
        uc_.mem_write(x0, src[:x2])
        uc_.reg_write(UC_ARM64_REG_X0, x0)
        uc_.reg_write(UC_ARM64_REG_PC, uc_.reg_read(UC_ARM64_REG_LR))

    def h_str0(uc_, addr, size, _):
        x11 = uc_.reg_read(UC_ARM64_REG_X11)
        x10 = uc_.reg_read(UC_ARM64_REG_X10)
        x12 = uc_.reg_read(UC_ARM64_REG_X12)
        x23 = uc_.reg_read(UC_ARM64_REG_X23)
        x27 = uc_.reg_read(UC_ARM64_REG_X27)
        x8 = uc_.reg_read(UC_ARM64_REG_X8)
        d0 = struct.unpack("<d", struct.pack("<Q", uc_.reg_read(UC_ARM64_REG_D0)))[0]
        writes.append(dict(pc=addr, kind="ZERO", dst=x11 - 8, x10=x10, x12=x12,
                           x23=x23, x27=x27, x8=x8, raw=0, dbl=0.0))

    def h_str1(uc_, addr, size, _):
        x11 = uc_.reg_read(UC_ARM64_REG_X11)
        raw = uc_.reg_read(UC_ARM64_REG_D0)
        d0 = struct.unpack("<d", struct.pack("<Q", raw))[0]
        src = x12_off = None
        x10 = uc_.reg_read(UC_ARM64_REG_X10)
        x12 = uc_.reg_read(UC_ARM64_REG_X12)
        x23 = uc_.reg_read(UC_ARM64_REG_X23)
        writes.append(dict(pc=addr, kind="D", dst=x11 - 8, x10=x10, x12=x12,
                           x23=x23, x27=uc_.reg_read(UC_ARM64_REG_X27),
                           x8=uc_.reg_read(UC_ARM64_REG_X8), raw=raw, dbl=d0,
                           srcaddr=x12 + x23))

    def h_expand_end(uc_, addr, size, _):
        state["expansions"] += 1
        if state["expansions"] > 64:
            state["done"] = True
            uc_.emu_stop()

    def h_unmapped(uc_, access, address, size, value, _):
        print("  UNMAPPED access type=%d addr=0x%x size=%d pc=0x%x"
              % (access, address, size, uc_.reg_read(UC_ARM64_REG_PC)))
        state["done"] = True
        uc_.emu_stop()
        return False

    uc.hook_add(UC_HOOK_CODE, h_tpidr, begin=HOOK_TPIDR, end=HOOK_TPIDR)
    uc.hook_add(UC_HOOK_CODE, h_memcpy, begin=HOOK_MEMCPY, end=HOOK_MEMCPY)
    uc.hook_add(UC_HOOK_CODE, h_str0, begin=HOOK_STR0, end=HOOK_STR0)
    uc.hook_add(UC_HOOK_CODE, h_str1, begin=HOOK_STR1, end=HOOK_STR1)
    uc.hook_add(UC_HOOK_CODE, h_expand_end, begin=HOOK_EXPAND_END, end=HOOK_EXPAND_END)
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, h_unmapped)

    print("  running: frames=%d arg6=%d shaper=%d" % (frames, arg6, shaper))
    try:
        uc.emu_start(FN, FN_END_GUARD, count=limit)
    except UcError as e:
        print("  UcError: %s  pc=0x%x" % (e, uc.reg_read(UC_ARM64_REG_PC)))
    print("  stopped pc=0x%x  writes=%d  memcpy=%d  expansions=%d"
          % (uc.reg_read(UC_ARM64_REG_PC), len(writes), len(state["memcpy"]),
             state["expansions"]))
    return uc, writes, state, n


if __name__ == "__main__":
    frames = int(sys.argv[1]) if len(sys.argv) > 1 else 64
    arg6 = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    uc, writes, state, n = run(frames=frames, arg6=arg6)

    print()
    print("memcpy calls: %d" % len(state["memcpy"]))
    for (x0, x1, x2, src) in state["memcpy"]:
        print("  dst=0x%x src=0x%x len=%d  first 8 doubles: %s"
              % (x0, x1, x2, ["%.6f" % v for v in struct.unpack("<8d", src[:64])]))

    print()
    print("thresholds at h+0x143a0: %s"
          % ["%.1f" % v for v in struct.unpack("<5d", bytes(uc.mem_read(HANDLE + 0x143a0, 40)))])
    print("handle+0xa3a0 first 8 doubles: %s"
          % ["%.6f" % v for v in struct.unpack("<8d", bytes(uc.mem_read(HANDLE + 0xa3a0, 64)))])

    print()
    print("writes to the expanded table: %d" % len(writes))
    for w in writes[:24]:
        print("  pc=0x%05x %-4s dst=h+0x%-7x x10=%-4d src=h+0x%-7x raw=0x%016x  dbl=%+.12e"
              % (w["pc"], w["kind"], w["dst"] - HANDLE, w["x10"],
                 w["dst"] and (w.get("srcaddr", 0) or 0), w["raw"], w["dbl"]))
    if len(writes) > 24:
        print("  ... %d more" % (len(writes) - 24))
    nz = [w for w in writes if w["kind"] == "D" and w["raw"] != 0]
    print("  non-zero writes: %d / %d" % (len(nz), len(writes)))