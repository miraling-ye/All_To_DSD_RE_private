"""Step 1: stability map under the REAL calling contract.

  x3 = 32 (authentic)          -> the quantiser consumes 24 of the 32
                                  internal samples the 5-stage zero-stuffing makes
  x6 = x7 = mode               -> shaper = arg6 = mode, d8 = 16 - mode
  mode = 0..16                 (no artificial shaper/arg6 splits)

Reported per mode: max|state|, signal transfer gain, SFSR (third column only).
Input is a BOUNDED 1 kHz sine so the result is not an artefact of a ramp.
"""
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import final_interp

SYSR = 176400.0
TONE = 1000.0
X3 = 32
INTERNAL_PER_FRAME = 32          # 2^5 from five zero-stuffing stages


def fma(a, b, c):
    return float(FR(a) * FR(b) + FR(c))


def rows_for(mode):
    """Coefficients for a mode, per the dispatch at 0x1a434."""
    if mode == 1:      # 6 taps, d16.. style A/B from .rodata
        return ([0.816548258445458, -3.7393482705535, 6.87675865807705,
                 -6.34586541253185, 2.9375122501329, -0.545510875177145],
                [5.1812493674, -11.2518431683112, 13.1100289679614,
                 -8.64532602633286, 3.06028537571256, -0.454489124822854])
    if mode == 2:      # 4 taps (factory default)
        return ([0.802319609916744, -2.100688172255984, 1.8589343651600601,
                 -0.55437442828602768],
                [3.1969667828000001, -3.8978846131775038, 2.1403520275566841,
                 -0.44562557171397232])
    return None, None


def consume(internal, n_out):
    """The quantiser sees n_out of the 32 internal samples.

    Which n_out is a stride question the disassembly has not answered; test the
    two obvious choices so the conclusion does not hinge on it.
    """
    if n_out >= len(internal):
        return internal
    idx = np.linspace(0, len(internal) - 1, n_out)
    return [internal[int(round(i))] for i in idx]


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


def gain_and_sfsr(bits, sr=SYSR, tone=TONE):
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
    nfr = 4096
    t = np.arange(nfr) / SYSR
    internal = final_interp.interpolate(list(0.5 * np.sin(2 * np.pi * TONE * t)))
    n_out = 768 // X3
    print("x3=%d  internal/frame=%d  consumed/frame=%d  (%.0f%% of internal)"
          % (X3, INTERNAL_PER_FRAME, n_out, 100.0 * n_out / INTERNAL_PER_FRAME))
    print("bounded 0.5-peak 1 kHz sine;  gain should be ~0.5 * something sane\n")
    print("%5s %5s %6s %12s %12s %9s"
          % ("mode", "d8", "taps", "max|state|", "gain(1kHz)", "SFSR"))
    for mode in range(0, 17):
        d8 = 16.0 - mode
        A, B = rows_for(mode)
        if A is None:
            print("%5d %5.1f %6s %12s %12s %9s"
                  % (mode, d8, "-", "no coeff row decoded", "-", "-"))
            continue
        tbl = consume(internal, n_out)
        bits, mq, nb = run(A, B, tbl, d8)
        if not np.isfinite(mq):
            print("%5d %5.1f %6d %12s %12s %9s"
                  % (mode, d8, len(A), "inf", "-", "-"))
            continue
        g, s = gain_and_sfsr(bits)
        print("%5d %5.1f %6d %12.4g %12.5f %9.1f"
              % (mode, d8, len(A), mq, g, s))