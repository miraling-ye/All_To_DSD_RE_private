"""Experiment 1: who writes h+0x203A0 between the last biquad and the quantiser?

Install a write watch over the whole table and log (PC, address, size, old, new).
Then report:
  * every PC that writes there
  * the byte range the quantiser actually consumes (x8 walk)
  * whether any write happens AFTER the last biquad store and BEFORE the first
    quantiser load -- i.e. whether a post-processing / scaling pass exists that
    I have not modelled.

handle base is 0x30000000 in this harness, so the table is at 0x30203A0.
"""
import struct
import sys
from collections import defaultdict

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\vendor_pull\re")
from uc_quant import build, HANDLE, INPUT, STACK, TLS  # noqa: E402
from unicorn import (UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED,  # noqa: E402
                     UC_HOOK_MEM_WRITE, UC_MEM_WRITE)
from unicorn.arm64_const import *  # noqa: E402

TABLE = HANDLE + 0x203A0
SPAN = 0x200000

# quantiser inner-loop landmarks
Q_ENTRY_SH1 = 0x1a3a0      # after shaper-1 coefficient loads
Q_TBL_SH1 = 0x1a3dc        # ldr d7,[x8]
Q_ENTRY_SH2 = 0x1a544
Q_CMP_SH2 = 0x1a578
BIQUAD_LAST = 0x1a314      # end of the 5-stage loop (0x1a1b0 b.eq)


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

    log = []
    state = {"stage": "init", "last_biquad_pc": None, "q_start": None,
             "q_end": None, "tbl_min": None, "tbl_max": None}

    def on_write(u, access, addr, size, value, _):
        pc = u.reg_read(UC_ARM64_REG_PC)
        try:
            old = bytes(u.mem_read(addr, size))
        except Exception:
            old = None
        log.append((state["stage"], pc, addr, size, old, value))
        if addr < TABLE + SPAN:
            lo = TABLE if state["tbl_min"] is None else min(state["tbl_min"], addr)
            hi = addr + size
            state["tbl_max"] = hi if state["tbl_max"] is None else max(state["tbl_max"], hi)
            state["tbl_min"] = lo

    uc.hook_add(UC_HOOK_MEM_WRITE, on_write,
                user_data=None, begin=TABLE, end=TABLE + SPAN)

    def h_stage(u, a, s, _):
        state["stage"] = "after_5stage"

    def h_q(u, a, s, _):
        state["stage"] = "quantiser"
        x8 = u.reg_read(UC_ARM64_REG_X8)
        if state["q_start"] is None:
            state["q_start"] = x8
        state["q_end"] = x8

    for addr in (BIQUAD_LAST,):
        uc.hook_add(UC_HOOK_CODE, h_stage, begin=addr, end=addr)
    qmap = {Q_ENTRY_SH1: h_q, Q_TBL_SH1: h_q, Q_ENTRY_SH2: h_q, Q_CMP_SH2: h_q}
    for addr, fn in qmap.items():
        uc.hook_add(UC_HOOK_CODE, fn, begin=addr, end=addr)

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
    return log, state


if __name__ == "__main__":
    for shaper in (1, 2):
        log, st = run(frames=16, shaper=shaper)
        print("=" * 78)
        print("shaper = %d   writes captured: %d" % (shaper, len(log)))
        bypc = defaultdict(lambda: [0, None, None])
        for stage, pc, addr, size, old, val in log:
            e = bypc[pc]
            e[0] += 1
            e[1] = addr if e[1] is None else min(e[1], addr)
            e[2] = addr + size if e[2] is None else max(e[2], addr + size)
        print("  %-10s %7s  %-24s %s" % ("stage", "count", "PC", "addr range"))
        seen = set()
        for stage, pc, addr, size, old, val in log:
            if pc in seen:
                continue
            seen.add(pc)
            n, lo, hi = bypc[pc]
            print("  %-10s %7d  0x%06x        0x%06x..0x%06x"
                  % (stage, n, pc, lo, hi))
        stages = defaultdict(int)
        for stage, pc, addr, size, old, val in log:
            stages[stage] += 1
        print("  writes per stage: %s" % dict(stages))
        if st["q_start"]:
            print("  quantiser consumed x8: 0x%06x .. 0x%06x  (%d doubles)"
                  % (st["q_start"], st["q_end"],
                     (st["q_end"] - st["q_start"]) // 8 + 1))
        if st["tbl_min"]:
            print("  table written: 0x%06x .. 0x%06x" % (st["tbl_min"], st["tbl_max"]))
        post = [x for x in log if x[0] == "after_5stage"]
        print("  writes AFTER the 5-stage loop finished: %d" % len(post))
        for stage, pc, addr, size, old, val in post[:12]:
            o = struct.unpack("<d", old)[0] if (old and size == 8) else None
            print("     pc=0x%06x addr=0x%06x size=%d old=%s"
                  % (pc, addr, size, ("%.6g" % o) if o is not None else "-"))
        print()