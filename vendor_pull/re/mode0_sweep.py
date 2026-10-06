"""Complete the mode space: decode mode 0 (the 8-tap branch at 0x1a448) and sweep
modes 0/1/2 with ALL 32 internal samples fed to the quantiser.

mode >= 3 does no quantisation at all (0x1a444 cbnz w26,#0x1a424 just advances
pointers), so the meaningful space is {0, 1, 2}.

No stride guessing: the 24-of-32 selection rule is still unknown, so feed the
full internal sequence and record that as an open variable.
"""
import struct
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\vendor_pull\re")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
from uc_quant import build, HANDLE, INPUT, STACK, TLS  # noqa: E402
from unicorn import UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED  # noqa: E402
from unicorn.arm64_const import *  # noqa: E402

import final_interp  # noqa: E402

SYSR = 176400.0
TONE = 1000.0


def fma(a, b, c):
    return float(FR(a) * FR(b) + FR(c))


def decode_mode0(frames=16, stop_pc=0x1a14c):
    """Read mode 0's 8 A/B coefficients from the real register file."""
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
                 (UC_ARM64_REG_X3, 0x20), (UC_ARM64_REG_X5, 1),
                 (UC_ARM64_REG_X6, 0), (UC_ARM64_REG_X7, 0)):
        uc.reg_write(r, v)

    got = {}

    def md(a):
        return struct.unpack("<d", bytes(uc.mem_read(a, 8)))[0]

    def dbl(r):
        return struct.unpack("<d", struct.pack("<Q", uc.reg_read(r)))[0]

    def h(u, a, s, _):
        if got:
            return
        R = uc.reg_read
        base11 = R(UC_ARM64_REG_X11)          # adrp'd just before 0x1a474
        try:
            got["A"] = [md(base11 + 0xed8), md(base11 + 0xe68), md(base11 + 0xef8)]
            got["B"] = [md(R(UC_ARM64_REG_X3) + 0xe98),
                        md(R(UC_ARM64_REG_X4) + 0xf60),
                        md(R(UC_ARM64_REG_X5) + 0xf98)]
            got["A"] += [dbl(UC_ARM64_REG_D4), dbl(UC_ARM64_REG_D7)]
            got["B"] += [dbl(UC_ARM64_REG_D5), dbl(UC_ARM64_REG_D2)]
        except Exception as e:
            got["err"] = str(e)

    uc.hook_add(UC_HOOK_CODE, h, begin=0x1a480, end=0x1a480)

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
    return got


ROWS = {
    1: ([0.816548258445458, -3.7393482705535, 6.87675865807705,
         -6.34586541253185, 2.9375122501329, -0.545510875177145],
        [5.1812493674, -11.2518431683112, 13.1100289679614,
         -8.64532602633286, 3.06028537571256, -0.454489124822854]),
    2: ([0.802319609916744, -2.100688172255984, 1.8589343651600601,
         -0.55437442828602768],
        [3.1969667828000001, -3.8978846131775038, 2.1403520275566841,
         -0.44562557171397232]),
}


def run(A, B, tbl, d8, cap=131072, guard=1e12):
    n = len(A)
    s = [0.0] * n
    bits = []
    for i in range(min(cap, len(tbl))):
        v = s[0] * A[0]
        for k in range(1, n):
            v = fma(s[k], A[k], v)
        v = fma(tbl[i], d8, v)
        u = s[0] * B[0]
        for k in range(1, n):
            u = fma(s[k], B[k], u)
        new = (u + v) + (1.0 if v < 0.0 else -1.0)
        s = [new] + s[:n - 1]
        bits.append(1 if v >= 0.0 else 0)
        if not (abs(new) < guard):
            return bits, float("inf"), i
    return bits, max(abs(x) for x in s), min(cap, len(tbl))


def measure(bits, sr=SYSR, tone=TONE):
    x = 2.0 * np.asarray(bits, dtype=np.float64) - 1.0
    y = np.convolve(x, np.ones(16) / 16.0, mode="same")[::16]
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / sr)
    band = (fr >= 20) & (fr <= 20000)
    near = np.abs(fr - tone) < 25
    i = int(np.argmax(np.where(near, sp, 0.0)))
    t, r = float(sp[i]), float(np.sqrt((sp[band & ~near] ** 2).sum()))
    return t, (20 * np.log10(t / r) if r > 0 else float("inf"))


if __name__ == "__main__":
    m0 = decode_mode0()
    print("mode 0 decode: %s" % ({k: (["%.6g" % x for x in v] if k in "AB" else v)
                                   for k, v in m0.items()}))
    if "A" in m0 and len(m0["A"]) == 6:
        ROWS[0] = (m0["A"], m0["B"])

    nfr = 8192
    t = np.arange(nfr) / SYSR
    internal = final_interp.interpolate(list(0.5 * np.sin(2 * np.pi * TONE * t)))
    print("\nall %d internal samples fed (stride rule still unknown)"
          % len(internal))
    print("%5s %5s %5s %12s %13s %9s"
          % ("mode", "d8", "taps", "max|state|", "gain(1kHz)", "SFSR"))
    for mode in sorted(ROWS):
        d8 = 16.0 - mode
        A, B = ROWS[mode]
        bits, mq, nb = run(A, B, internal, d8)
        if not np.isfinite(mq):
            print("%5d %5.1f %5d %12s %13s %9s" % (mode, d8, len(A), "inf", "-", "-"))
            continue
        g, s = measure(bits)
        print("%5d %5.1f %5d %12.4g %13.5f %9.1f"
              % (mode, d8, len(A), mq, g, s))
        c = [1.0] + [-(A[i] + B[i]) for i in range(len(A))]
        print("      sum(A)=%+.6f sum(B)=%.6f  max|pole|=%.6f"
              % (sum(A), sum(B), np.max(np.abs(np.roots(c)))))