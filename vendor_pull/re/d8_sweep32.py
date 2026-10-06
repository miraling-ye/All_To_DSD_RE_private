"""Sweep d8 with the CORRECTED 32x interpolator ratio.

d8 = 16 - arg6, and the earlier d8 sweep ran on the doubled (zero-padded)
array, so it has to be redone.  Everything derived from len() and duration.
"""
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
from final_interp import interpolate

PCM_RATE = 176400.0
OS = 32
INTERNAL = PCM_RATE * OS
DEC = 64
EFF = INTERNAL / DEC

SH = {
    1: ([0.816548258445458, -3.7393482705535, 6.87675865807705,
         -6.34586541253185, 2.9375122501329, -0.545510875177145],
        [5.1812493674, -11.2518431683112, 13.1100289679614,
         -8.64532602633286, 3.06028537571256, -0.454489124822854]),
    2: ([0.802319609916744, -2.100688172255984, 1.8589343651600601,
         -0.55437442828602768],
        [3.1969667828000001, -3.8978846131775038, 2.1403520275566841,
         -0.44562557171397232]),
}


def quant(tbl, A, B, d8, guard=1e12):
    n = len(A)
    s = [0.0] * n
    bits = np.empty(len(tbl), dtype=np.uint8)
    worst = 0.0
    for i, x in enumerate(tbl):
        v = s[0] * A[0]
        for k in range(1, n):
            v += s[k] * A[k]
        v += x * d8
        u = s[0] * B[0]
        for k in range(1, n):
            u += s[k] * B[k]
        bits[i] = 1 if v >= 0.0 else 0
        new = (u + v) + (1.0 if v < 0.0 else -1.0)
        s = [new] + s[:n - 1]
        m = max(abs(t) for t in s)
        if m > worst:
            worst = m
        if not (m < guard):
            return bits, float("inf")
    return bits, worst


def matched(y, freq, sr):
    t = np.arange(len(y)) / sr
    c = 2 * np.dot(y, np.cos(2 * np.pi * freq * t)) / len(y)
    s = 2 * np.dot(y, np.sin(2 * np.pi * freq * t)) / len(y)
    amp = float(np.hypot(c, s))
    fit = c * np.cos(2 * np.pi * freq * t) + s * np.sin(2 * np.pi * freq * t)
    return amp, float(np.std(y - fit))


def main():
    nin = int(round(PCM_RATE * 0.15))
    t = np.arange(nin) / PCM_RATE
    pcm = (0.1 * np.sin(2 * np.pi * 1000.0 * t)).tolist()
    tbl = interpolate(pcm)
    assert len(tbl) == OS * nin
    print("internal samples %d, effective rate %.0f Hz, input amp 0.1, 1 kHz"
          % (len(tbl), EFF), flush=True)
    for mode in (1, 2):
        A, B = SH[mode]
        print("\n=== mode %d (%d tap) ===" % (mode, len(A)), flush=True)
        print("%6s %12s %12s %9s %9s"
              % ("d8", "max|state|", "gain", "SFSR", "bitdens"), flush=True)
        for d8 in (1, 2, 4, 8, 12, 14, 15, 16, 20, 24, 32, 48, 64):
            bits, mq = quant(tbl, A, B, float(d8))
            if not np.isfinite(mq):
                print("%6d %12s %12s %9s %9.4f"
                      % (d8, "inf", "-", "-", float(bits.mean())), flush=True)
                continue
            y = 2.0 * bits.astype(np.float64) - 1.0
            y = np.convolve(y, np.ones(DEC) / DEC, mode="same")[::DEC]
            fund, resid = matched(y, 1000.0, EFF)
            sfsr = 20 * np.log10(fund / resid) if resid > 0 else float("inf")
            print("%6d %12.4g %12.3e %9.1f %9.4f"
                  % (d8, mq, fund / 0.1, sfsr, float(bits.mean())), flush=True)


if __name__ == "__main__":
    main()