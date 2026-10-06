"""Experiment 2: enumerate arg6 = 0..16 and map the stability/signal-transfer plane.

d8 = (double)(16 - arg6), so arg6=4 -> d8=12 (what the harness used).
Question: is there ANY arg6 for which the decoded ring is simultaneously bounded
AND passes the signal?
"""
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import final_interp

SYSR = 176400.0
TONE = 1000.0

SH1_A = [0.816548258445458, -3.7393482705535, 6.87675865807705,
         -6.34586541253185, 2.9375122501329, -0.545510875177145]
SH1_B = [5.1812493674, -11.2518431683112, 13.1100289679614,
         -8.64532602633286, 3.06028537571256, -0.454489124822854]
SH2_A = [0.802319609916744, -2.100688172255984, 1.8589343651600601,
         -0.55437442828602768]
SH2_B = [3.1969667828000001, -3.8978846131775038, 2.1403520275566841,
         -0.44562557171397232]


def fma(a, b, c):
    return float(FR(a) * FR(b) + FR(c))


def run(A, B, buf, d8, cap=131072, guard=1e12):
    n = len(A)
    s = [0.0] * n
    bits = []
    for i in range(min(cap, len(buf))):
        v = s[0] * A[0]
        for k in range(1, n):
            v = fma(s[k], A[k], v)
        v = fma(buf[i], d8, v)
        u = s[0] * B[0]
        for k in range(1, n):
            u = fma(s[k], B[k], u)
        new = (u + v) + (1.0 if v < 0.0 else -1.0)
        s = [new] + s[:n - 1]
        bits.append(1 if v >= 0.0 else 0)
        if not (abs(new) < guard):
            return bits, float("inf"), i
    return bits, max(abs(x) for x in s), min(cap, len(buf))


def meas(bits, sr=SYSR, tone=TONE):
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
    dens = float(np.mean(bits))
    s = 20 * np.log10(t / r) if r > 0 else float("inf")
    return t, r, s, dens


if __name__ == "__main__":
    nfr = 16384
    t = np.arange(nfr) / SYSR
    base = final_interp.interpolate(list(0.5 * np.sin(2 * np.pi * TONE * t)))
    print("input: 0.5 peak sine @1 kHz, interpolator peak %.5g" % max(abs(x) for x in base))
    for name, A, B in (("shaper 1 (6 tap)", SH1_A, SH1_B),
                       ("shaper 2 (4 tap, factory default)", SH2_A, SH2_B)):
        print("\n=== %s ===" % name)
        print("%6s %6s %12s %10s %11s %9s %8s"
              % ("arg6", "d8", "max|state|", "tone", "in-band", "SFSR", "bitden"))
        good = []
        for arg6 in range(0, 17):
            d8 = 16.0 - arg6
            bits, mq, nb = run(A, B, base, d8)
            if not np.isfinite(mq):
                print("%6d %6.1f %12s %10s %11s %9s %8s"
                      % (arg6, d8, "inf", "-", "-", "-", "-"))
                continue
            tt, rr, ss, dd = meas(bits)
            print("%6d %6.1f %12.4g %10.5f %11.3e %9.1f %8.4f"
                  % (arg6, d8, mq, tt, rr, ss, dd))
            if ss > 20.0:
                good.append((arg6, d8, ss))
        print("  arg6 values with SFSR > 20 dB AND bounded state: %s"
              % (good if good else "NONE"))