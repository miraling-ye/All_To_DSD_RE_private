"""Re-measure with the CORRECT 32x interpolator ratio.

final_interp.interpolate now returns exactly 32*n samples, so the internal rate
is  PCM_RATE * 32 = 5,644,800 Hz  (not 11,289,600).
Decimate by 64 -> 88,200 Hz effective.  Everything below derives the rate from
len() and the known input duration; nothing is assumed.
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
    "mode 1 (6 tap)": ([0.816548258445458, -3.7393482705535, 6.87675865807705,
                        -6.34586541253185, 2.9375122501329, -0.545510875177145],
                       [5.1812493674, -11.2518431683112, 13.1100289679614,
                        -8.64532602633286, 3.06028537571256, -0.454489124822854], 1),
    "mode 2 (4 tap, factory default)":
                      ([0.802319609916744, -2.100688172255984, 1.8589343651600601,
                        -0.55437442828602768],
                       [3.1969667828000001, -3.8978846131775038, 2.1403520275566841,
                        -0.44562557171397232], 2),
}


def quant(tbl, A, B, d8, guard=1e9):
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
    if freq <= 0:
        return float(np.mean(y)), float(np.std(y))
    t = np.arange(len(y)) / sr
    c = 2 * np.dot(y, np.cos(2 * np.pi * freq * t)) / len(y)
    s = 2 * np.dot(y, np.sin(2 * np.pi * freq * t)) / len(y)
    amp = float(np.hypot(c, s))
    fit = c * np.cos(2 * np.pi * freq * t) + s * np.sin(2 * np.pi * freq * t)
    return amp, float(np.std(y - fit))


def build(amp, freq, seconds):
    nin = int(round(PCM_RATE * seconds))
    t = np.arange(nin) / PCM_RATE
    pcm = (amp * np.sin(2 * np.pi * freq * t)).tolist() if freq else [amp] * nin
    out = interpolate(pcm)
    assert len(out) == OS * nin, (len(out), OS * nin)
    return out


def main():
    print("interpolator: 32x -> internal %.0f Hz, dec %d -> %.0f Hz effective"
          % (INTERNAL, DEC, EFF), flush=True)
    for label, (A, B, mode) in SH.items():
        d8 = 16.0 - mode
        print("\n" + "=" * 70)
        print("=== %s  d8=%.1f ===" % (label, d8), flush=True)
        print("%10s %12s %12s %9s %9s"
              % ("amplitude", "max|state|", "gain", "SFSR", "bitdens"), flush=True)
        for amp in (1e-6, 1e-5, 1e-4, 3e-4, 1e-3, 3e-3, 1e-2, 3e-2,
                    0.1, 0.2, 0.5):
            tbl = build(amp, 1000.0, 0.05)
            bits, mq = quant(tbl, A, B, d8)
            if not np.isfinite(mq):
                print("%10.1e %12s %12s %9s %9.4f"
                      % (amp, "inf", "-", "-", float(bits.mean())), flush=True)
                continue
            y = 2.0 * bits.astype(np.float64) - 1.0
            y = np.convolve(y, np.ones(DEC) / DEC, mode="same")[::DEC]
            fund, resid = matched(y, 1000.0, EFF)
            sfsr = 20 * np.log10(fund / resid) if resid > 0 else float("inf")
            print("%10.1e %12.4g %12.3e %9.1f %9.4f"
                  % (amp, mq, fund / amp, sfsr, float(bits.mean())), flush=True)

        print("  -- frequency sweep at 0.1 --", flush=True)
        print("%10s %12s %12s %9s" % ("freq", "max|state|", "gain", "SFSR"),
              flush=True)
        for freq in (0, 100, 1000, 5000, 10000, 20000):
            tbl = build(0.1, freq, 0.05)
            bits, mq = quant(tbl, A, B, d8)
            if not np.isfinite(mq):
                print("%10d %12s %12s %9s" % (freq, "inf", "-", "-"), flush=True)
                continue
            y = 2.0 * bits.astype(np.float64) - 1.0
            y = np.convolve(y, np.ones(DEC) / DEC, mode="same")[::DEC]
            fund, resid = matched(y, freq, EFF)
            sfsr = 20 * np.log10(fund / resid) if resid > 0 and fund > 0 \
                else float("nan")
            print("%10d %12.4g %12.3e %9.1f"
                  % (freq, mq, fund / 0.1, sfsr), flush=True)

        print("  -- octave noise distribution at 0.1 / 1 kHz --", flush=True)
        tbl = build(0.1, 1000.0, 0.4)
        bits, mq = quant(tbl, A, B, d8)
        y = 2.0 * bits.astype(np.float64) - 1.0
        y = np.convolve(y, np.ones(DEC) / DEC, mode="same")[::DEC]
        w = np.hanning(len(y))
        sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
        fr = np.fft.rfftfreq(len(y), 1.0 / EFF)
        out = []
        for lo, hi in ((20, 200), (200, 2000), (2000, 20000), (20000, 40000)):
            m = (fr >= lo) & (fr < hi)
            out.append("%d-%d:%.1f" % (lo, hi, 10 * np.log10((sp[m] ** 2).sum() + 1e-30)))
        print("    ", "  ".join(out), flush=True)


if __name__ == "__main__":
    main()