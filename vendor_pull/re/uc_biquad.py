"""Third pass: map the 512 KiB ring history and capture the biquad exactly.

Biquad loop (0x1a250 - 0x1a310), per iteration:
    x4 = h + 0xA03A0 (+8 each iteration)      output pointer, walks forward
    x7 = x4 - 0x80000                          ring history read pointer
    d0 = [x7]                                  ring sample
    d0 = d0 * d14                              scale
    ... 2nd-order IIR, state at h+0x210+48*x8 ...
    [x7] = out ; [x4] = out
    d0 = 2 * [x9]  where x9 = h+0x1403A0+8*x8 (the threshold)
    loop while d0 > (double)w5, w5 from 1

So the loop runs 2*threshold[x8] times; total 2*(128+256+512+1024+2048) = 7936,
which is exactly the number of table writes observed.  Note x4 starts at the
memcpy destination h+0xA03A0, so the filter output overwrites the PCM copy, and
the quantiser reads h+0x203A0 (the zero-stuffed copy made earlier).
"""
import struct
import sys

from unicorn import Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED
from unicorn.arm64_const import *

SO = "vendor_pull/lib64/libfiioaudio.so"
HANDLE = 0x30000000            # moved up so h-0x80000 is mappable
HSZ = 0x400000
STACK = 0x38000000
INPUT = 0x36000000
TLS = 0x39000000

HOOKS = {
    0x1a254: "read_ring",       # ldr d0,[x7]   (hook fires before -> read x7)
    0x1a258: "scaled",          # fmul d0,d0,d14
    0x1a25c: "post_scale",      # after the fmul, before the channel branch
    0x1a2e4: "store_ring",      # str d0,[x7]
    0x1a2e8: "store_out",       # str d0,[x4]
    0x1a308: "loop_cond",       # fcmp d0,d1
}
HOOK_MEMCPY = 0x1e040
HOOK_TPIDR = 0x19dc0


def rd(u, r):
    return u.reg_read(r)


def build():
    uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
    d = open(SO, "rb").read()
    po, = struct.unpack_from("<Q", d, 0x20)
    ps, pn = struct.unpack_from("<HH", d, 0x36)
    for i in range(pn):
        o = po + i * ps
        if struct.unpack_from("<I", d, o)[0] != 1:
            continue
        off, va, _pa, fsz, msz, _al = struct.unpack_from("<QQQQQQ", d, o + 8)
        base = va & ~0xFFF
        size = ((va + msz - base) + 0xFFF) & ~0xFFF
        try:
            uc.mem_map(base, size)
        except Exception:
            pass
        if fsz:
            uc.mem_write(va, d[off:off + fsz])
    for base, size in ((HANDLE, HSZ), (HANDLE - 0x100000, 0x100000),
                       (STACK, 0x200000), (INPUT, 0x400000), (TLS, 0x10000)):
        try:
            uc.mem_map(base, size)
        except Exception:
            pass
    uc.mem_write(0x1f410, struct.pack("<Q", HANDLE))
    return uc


def run(frames=128, arg6=4, history="zero", limit=60_000_000, cap=40):
    uc = build()
    nbytes = frames * 6
    buf = bytearray(nbytes)
    for i in range(frames):
        w = (i + 1) * 256
        buf[i * 6 + 0] = (w >> 8) & 0xFF
        buf[i * 6 + 1] = (w >> 16) & 0xFF
        buf[i * 6 + 2] = (w >> 24) & 0xFF
        buf[i * 6 + 3] = 0
        buf[i * 6 + 4] = 0
        buf[i * 6 + 5] = 0x80
    uc.mem_write(INPUT, bytes(buf))

    if history == "ramp":
        # prefill the 512 KiB ring with a ramp so a filter's memory is visible
        n = (0x80000) // 8
        uc.mem_write(HANDLE + 0xA03A0 - 0x80000,
                     struct.pack("<%dd" % n, *[float(i % 97) for i in range(n)]))

    sp = STACK + 0x200000 - 0x800
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X29, sp + 0x170)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)
    uc.reg_write(UC_ARM64_REG_X0, INPUT)
    uc.reg_write(UC_ARM64_REG_X2, nbytes)
    uc.reg_write(UC_ARM64_REG_X3, 0x18)
    uc.reg_write(UC_ARM64_REG_X5, 1)
    uc.reg_write(UC_ARM64_REG_X6, 1)
    uc.reg_write(UC_ARM64_REG_X7, arg6)

    log = {"iters": 0, "rows": [], "memcpy": None, "err": None, "d14": None,
           "d15": None, "d9": None, "d10": None, "d11": None, "d12": None, "d13": None}

    def dbl(u, r):
        return struct.unpack("<d", struct.pack("<Q", u.reg_read(r)))[0]

    def h_tpidr(u, a, s, _):
        u.mem_write(TLS + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DEC0DE))
        u.reg_write(UC_ARM64_REG_X10, 0xC0DEC0DEC0DEC0DE)
        u.reg_write(UC_ARM64_REG_PC, a + 4)
        u.reg_write(14, TLS)

    def h_memcpy(u, a, s, _):
        x0, x1, x2 = (rd(u, r) for r in (UC_ARM64_REG_X0, UC_ARM64_REG_X1, UC_ARM64_REG_X2))
        u.mem_write(x0, bytes(u.mem_read(x1, x2)))
        log["memcpy"] = (x0, x1, x2)
        u.reg_write(UC_ARM64_REG_X0, x0)
        u.reg_write(UC_ARM64_REG_PC, rd(u, UC_ARM64_REG_LR))

    def mk(name):
        def f(u, a, s, _):
            log["iters"] += 1
            if len(log["rows"]) < cap * 8:
                x3 = rd(u, UC_ARM64_REG_X3)
                x4 = rd(u, UC_ARM64_REG_X4)
                x7 = rd(u, UC_ARM64_REG_X7)
                x8 = rd(u, UC_ARM64_REG_X8)
                x28 = rd(u, UC_ARM64_REG_X28)
                row = dict(ev=name, x3=x3, x4=x4, x7=x7, x8=x8, ch=x28,
                           d0=dbl(u, UC_ARM64_REG_D0), d1=dbl(u, UC_ARM64_REG_D1),
                           d2=dbl(u, UC_ARM64_REG_D2), d3=dbl(u, UC_ARM64_REG_D3),
                           d4=dbl(u, UC_ARM64_REG_D4), d5=dbl(u, UC_ARM64_REG_D5))
                if name == "post_scale":
                    log["d14"] = dbl(u, UC_ARM64_REG_D14)
                row["mem"] = {}
                for off in (0x210, 0x218, 0x220, 0x228, 0x230, 0x238):
                    try:
                        row["mem"][off] = struct.unpack("<d", bytes(u.mem_read(x3 + off, 8)))[0]
                    except Exception:
                        row["mem"][off] = None
                try:
                    row["ring"] = struct.unpack("<d", bytes(u.mem_read(x7, 8)))[0]
                except Exception:
                    row["ring"] = None
                log["rows"].append(row)
        return f

    for a, n in HOOKS.items():
        uc.hook_add(UC_HOOK_CODE, mk(n), begin=a, end=a)
    uc.hook_add(UC_HOOK_CODE, h_tpidr, begin=HOOK_TPIDR, end=HOOK_TPIDR)
    uc.hook_add(UC_HOOK_CODE, h_memcpy, begin=HOOK_MEMCPY, end=HOOK_MEMCPY)

    def h_unmapped(u, ac, addr, size, val, _):
        log["err"] = "unmapped %d @0x%x pc=0x%x" % (ac, addr, rd(u, UC_ARM64_REG_PC))
        u.emu_stop()
        return False

    uc.hook_add(UC_HOOK_MEM_UNMAPPED, h_unmapped)
    try:
        uc.emu_start(0x19d90, 0x1a314, count=limit)
    except Exception as e:
        log["err"] = "%s pc=0x%x" % (e, rd(u_pc := uc, UC_ARM64_REG_PC))
    log["iters"] = log["iters"] // len(HOOKS)
    return uc, log


if __name__ == "__main__":
    frames = int(sys.argv[1]) if len(sys.argv) > 1 else 128
    arg6 = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    hist = sys.argv[3] if len(sys.argv) > 3 else "zero"
    uc, log = run(frames=frames, arg6=arg6, history=hist)
    print("frames=%d arg6=%d history=%s  biquad iterations=%d  err=%s"
          % (frames, arg6, hist, log["iters"], log["err"]))
    if log["memcpy"]:
        print("memcpy: dst=%s src=%s len=%s" % tuple(hex(v) for v in log["memcpy"]))
    else:
        print("memcpy: none")
    print("d14 (ring scale) = %.12g" % (log["d14"] or float("nan")))
    print("d9=%.9g d10=%.9g d11=%.9g d12=%.9g d13=%.9g d15=%.9g"
          % tuple(log[k] if log[k] is not None else float("nan")
                  for k in ("d9", "d10", "d11", "d12", "d13", "d15")))
    print()
    rows = log["rows"]
    # group the first iterations into per-sample tuples
    per = {}
    for r in rows:
        per.setdefault(r["ev"], []).append(r)
    for ev in ("read_ring", "post_scale", "store_out"):
        rs = per.get(ev, [])[:8]
        if not rs:
            continue
        print("--- %s ---" % ev)
        for r in rs:
            st = " ".join("%+.4g" % (r["mem"][o] if r["mem"][o] is not None else float("nan"))
                          for o in (0x210, 0x218, 0x220, 0x228, 0x230, 0x238))
            print("  x8=%d ch=%d x7-h=%+d x4-h=0x%x d0=%+.9g ring=%+.9g state=[%s]"
                  % (r["x8"], r["ch"], r["x7"] - HANDLE, r["x4"] - HANDLE,
                     r["d0"], r["ring"] if r["ring"] is not None else float("nan"), st))
        print()