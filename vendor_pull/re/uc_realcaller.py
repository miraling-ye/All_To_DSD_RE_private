"""Run the REAL caller into 0x1305c so the register file is authentic.

Instead of hand-building x0/x1/x2/x3/x5 (which is how the earlier harness went
wrong: x3=24 instead of 32, x1 never set), start emulation at 0x12e80 -- the
basic block that feeds the call -- and let the CPU execute up to the call.

Path taken (0x12e80 .. 0x1305c):
  0x12e8c ldr w21, [x23,#0x70]
  0x12e90 ldr w19, [x23,#0x68]      <- mode = shaper = arg6
  0x12e94 ldr w24, [x23,#0x5c]
  0x12e98 bl  memset                (hooked, no-op)
  0x12ea4 cmp w24, 0x1A000002
  0x12ea8 b.ne 0x13038              <- [x23+0x5c] != magic -> DSD path
  0x13038 ... 0x1305c bl get_pcm2dsd_data

Only x23 and sp need to be valid before the call; x20/x25/x26/x28 are only used
after it.  Everything the callee sees (x0..x7, x19..x28, sp) is then produced by
the real instruction stream.
"""
import struct
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\vendor_pull\re")
from uc_quant import build, HANDLE, INPUT, STACK, TLS  # noqa: E402
from unicorn import (UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED,  # noqa: E402
                     UC_HOOK_INTR)
from unicorn.arm64_const import *  # noqa: E402

CTX = 0x34000000          # x20
SET = CTX + 0x200000      # x23 -> settings struct
SPT = STACK + 0x200000 - 0x2000
SRC = CTX + 0x400000      # x0 = x20 + 0x400000
DST = CTX + 0xC0005A      # x1 = x20 + 0xC0005A

ENTRY = 0x12e80
CALL = 0x1305c

XR = {n: (UC_ARM64_REG_X0 + n if n < 29 else UC_ARM64_REG_SP)
      for n in range(31)}
XR[31] = UC_ARM64_REG_SP


def setup_ctx(uc, mode, nbytes, bytes_per_frame=6):
    """Build the context object the real code expects, then let it run."""
    try:
        uc.mem_map(CTX, 0x1000000)
    except Exception:
        pass
    uc.mem_write(SRC, bytes(max(4096, nbytes)))
    uc.mem_write(DST, bytes(4096))
    # settings struct: only the fields the pre-call code actually reads
    st = bytearray(0x1000)
    struct.pack_into("<I", st, 0x5C, 0x11111111)   # != 0x1A000002 -> DSD path
    struct.pack_into("<I", st, 0x68, mode & 0xFFFFFFFF)   # mode = shaper = arg6
    struct.pack_into("<I", st, 0x70, 1)            # -> x5 = w21
    uc.mem_write(SET, bytes(st))

    sp = SPT
    uc.mem_write(sp, bytes(0x2000))
    uc.mem_write(sp + 0x90, struct.pack("<Q", CTX + 0x800000))  # [sp+0x90] = memset dst
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X20, CTX)
    uc.reg_write(UC_ARM64_REG_X23, SET)
    uc.reg_write(UC_ARM64_REG_X28, 0)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)
    uc.reg_write(UC_ARM64_REG_X30, 0x1f000)


def run(mode=2, nframes=64, stop_pc=0x1a14c, verbose=True):
    uc = build()
    nbytes = nframes * 6
    setup_ctx(uc, mode, nbytes)
    snap = {}
    hit = {"call": False}

    def h_memset(u, a, s, _):
        u.reg_write(UC_ARM64_REG_PC, u.reg_read(UC_ARM64_REG_LR))

    def h_log(u, a, s, _):
        u.reg_write(UC_ARM64_REG_PC, u.reg_read(UC_ARM64_REG_LR))

    def h_call(u, a, s, _):
        hit["call"] = True
        for n in range(31):
            snap["x%d" % n] = u.reg_read(XR[n])
        snap["sp"] = u.reg_read(UC_ARM64_REG_SP)
        snap["lr"] = u.reg_read(UC_ARM64_REG_LR)

    def h_tpidr(u, a, s, _):
        u.mem_write(TLS + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DE0DE))
        u.reg_write(UC_ARM64_REG_X10, 0xC0DEC0DEC0DE0DE)
        u.reg_write(UC_ARM64_REG_PC, a + 4)
        u.reg_write(14, TLS)

    for a, f in ((0x1e060, h_memset), (0x1dac0, h_log),
                 (CALL, h_call), (0x19dc0, h_tpidr)):
        uc.hook_add(UC_HOOK_CODE, f, begin=a, end=a)

    def unm(u, ac, addr, size, v, _):
        print("  unmapped access at pc=0x%x addr=0x%x size=%d" %
              (u.reg_read(UC_ARM64_REG_PC), addr, size))
        u.emu_stop()
        return False
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, unm)

    def on_intr(u, intno, _):
        pc = u.reg_read(UC_ARM64_REG_PC)
        print("  CPU exception intno=%d at pc=0x%x  x20=0x%x x23=0x%x sp=0x%x"
              % (intno, pc, u.reg_read(UC_ARM64_REG_X20),
                 u.reg_read(UC_ARM64_REG_X23), u.reg_read(UC_ARM64_REG_SP)))
        u.emu_stop()
    uc.hook_add(UC_HOOK_INTR, on_intr)

    try:
        uc.emu_start(ENTRY, stop_pc, count=400_000_000)
    except Exception as e:
        print("  emu stopped: %s at pc=0x%x" % (e, uc.reg_read(UC_ARM64_REG_PC)))
    if verbose:
        print("reached 0x1305c: %s   final pc = 0x%x" % (hit["call"], uc.reg_read(UC_ARM64_REG_PC)))
    return snap, uc


if __name__ == "__main__":
    import sys as _s
    modes = [int(a) for a in _s.argv[1:]] or [2]
    for m in modes:
        print("=" * 70)
        print("mode = %d  (shaper = arg6 = mode)" % m)
        snap, uc = run(mode=m)
        if not snap:
            print("  never reached the call; pc=0x%x" % uc.reg_read(UC_ARM64_REG_PC))
            continue
        print("  authentic register file at 0x1305c:")
        print("    x0=0x%012x  x1=0x%012x  x2=%-10d x3=%-4d x4=%-4d x5=%-4d x6=%-4d x7=%-4d"
              % (snap["x0"], snap["x1"], snap["x2"], snap["x3"], snap["x4"],
                 snap["x5"], snap["x6"], snap["x7"]))
        print("    x19=%-4d x20=0x%012x x23=0x%012x x28=%-3d sp=0x%012x"
              % (snap["x19"], snap["x20"], snap["x23"], snap["x28"], snap["sp"]))
        print("    -> shaper=x6=%d  arg6=x7=%d  d8=%g  x3(OS)=%d"
              % (snap["x6"], snap["x7"], 16.0 - snap["x7"], snap["x3"]))
        print("    final pc=0x%x" % uc.reg_read(UC_ARM64_REG_PC))