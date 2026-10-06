# -*- coding: utf-8 -*-
"""Did the spectrum MOVE when the shaper changed?

Two panels only, as required:
  1. absolute PSD, dB re 1 Hz/FS^2
  2. the same curves normalised by each capture's own overall RMS over
     20-96 kHz -- one fixed, declared rule, no search for a best gain

Reported per shaper, measured (not fitted):
  * the frequency of the out-of-band maximum
  * the frequency of the deepest notch between 60 and 90 kHz
  * pairwise differences against shaper 2

The static model predicts the NTF zero pair sits at 12.00 / 21.08 / 25.42 kHz
@ DSD64 for shapers 2 / 1 / 0.  The absolute internal rate is still unknown,
so only the MOVEMENT and its direction are meaningful -- not the absolute
positions.
"""
import os
import sys

import numpy as np
from scipy.signal import welch

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
from b1_confirm import RATE, GUARD                              # noqa: E402

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
NPER = 262144
SHAPERS = [2, 1, 0]
ORDER = {2: 4, 1: 6, 0: 8}
ZPAIR = {2: 12.00, 1: 21.08, 0: 25.42}


def psd(name):
    a = np.load(os.path.join(TMP, name)).astype(np.float64)
    y = a[int(GUARD * RATE):].mean(axis=1)
    f, p = welch(y, fs=RATE, window="hann", nperseg=NPER,
                 noverlap=NPER // 2, detrend="constant", scaling="density")
    return f, p


def band(f, p, lo, hi):
    m = (f >= lo) & (f < min(hi, RATE / 2))
    return float(p[m].sum())


def main():
    have = {n: os.path.join(TMP, "b2_sh%d_silence.npy" % n) for n in SHAPERS}
    have = {n: v for n, v in have.items() if os.path.exists(v)}
    if not have:
        print("no shaper captures found")
        return
    D = {}
    for n, p in have.items():
        f, pw = psd(p)
        D[n] = (f, pw, 10 * np.log10(np.maximum(pw, 1e-300)))
    f = D[list(D)[0]][0]

    print("=" * 92)
    print("per-capture reference levels (dB re 1 Hz/FS^2, integrated)")
    print("=" * 92)
    print("%-8s %-7s %9s %9s %9s %9s %9s"
          % ("shaper", "order", "20-96k", "20-20k", "30-44k", "44-60k", "60-96k"))
    ref = {}
    for n in sorted(D, reverse=True):
        _, pw, _ = D[n]
        tot = band(f, pw, 20, 96000)
        ref[n] = tot
        print("%-8d %-7d %9.2f %9.2f %9.2f %9.2f %9.2f"
              % (n, ORDER[n], 10 * np.log10(tot),
                 10 * np.log10(band(f, pw, 20, 20000)),
                 10 * np.log10(band(f, pw, 30000, 44000)),
                 10 * np.log10(band(f, pw, 44000, 60000)),
                 10 * np.log10(band(f, pw, 60000, 96000))))

    print("\n" + "=" * 92)
    print("measured spectral landmarks (peak and notch; measured, not fitted)")
    print("=" * 92)
    print("%-8s %-7s %14s %16s %18s"
          % ("shaper", "order", "out-of-band peak", "notch in 60-90k",
             "model zero pair"))
    ff = np.linspace(20e3, 96e3, 4000)
    norm = {}
    for n in sorted(D, reverse=True):
        _, _, db = D[n]
        y = np.interp(ff, f, db) - 10 * np.log10(ref[n])   # fixed RMS rule
        norm[n] = y
        m = (ff >= 30000) & (ff < 96000)
        ip = int(np.argmax(np.where(m, y, -1e9)))
        m2 = (ff >= 60000) & (ff < 90000)
        inn = int(np.argmin(np.where(m2, y, 1e9)))
        print("%-8d %-7d %9.2f kHz %11.2f kHz %13.2f kHz"
              % (n, ORDER[n], ff[ip] / 1e3, ff[inn] / 1e3, ZPAIR[n]))

    print("\n" + "=" * 92)
    print("pairwise difference of the RMS-normalised curves (dB)")
    print("=" * 92)
    ns = sorted(norm, reverse=True)
    print("%-16s %s" % ("", " ".join("%12s" % ("shaper %d" % n) for n in ns)))
    for a in ns:
        row = []
        for b in ns:
            row.append(0.0 if a == b else
                       float(np.sqrt(np.mean((norm[a] - norm[b]) ** 2))))
        print("%-16s %s" % ("shaper %d" % a,
                            " ".join("%12.2f" % v for v in row)))
    print("\n  RMS of the difference: 0 = identical shape, large = it moved")

    print("\n" + "=" * 92)
    print("band deltas against shaper 2 (RMS-normalised, dB)")
    print("=" * 92)
    bands = [("20-20k", 20, 20000), ("20-30k", 20000, 30000),
             ("30-40k", 30000, 40000), ("40-44k", 40000, 44000),
             ("44-50k", 44000, 50000), ("50-60k", 50000, 60000),
             ("60-70k", 60000, 70000), ("70-80k", 70000, 80000),
             ("80-96k", 80000, 96000)]
    ref_n = norm[2] if 2 in norm else norm[ns[0]]
    print("%-10s %s" % ("band", " ".join("%12s" % ("sh%d" % n) for n in ns)))
    for lab, lo, hi in bands:
        m = (ff >= lo * 1e3) & (ff < hi * 1e3)
        row = []
        for n in ns:
            row.append(float(np.sqrt(np.mean((norm[n][m] - ref_n[m]) ** 2))))
        print("%-10s %s" % (lab, " ".join("%12.2f" % v for v in row)))
    print("\n  (RMS difference vs shaper 2 inside each band, dB)")

    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except Exception:
        return
    fig, ax = plt.subplots(2, 1, figsize=(11.5, 8.5), sharex=True)
    cols = {2: "tab:blue", 1: "tab:orange", 0: "tab:green"}
    for n in sorted(D, reverse=True):
        _, _, db = D[n]
        ax[0].plot(ff / 1e3, np.interp(ff, f, db), lw=1.4, color=cols[n],
                   label="shaper %d (order %d, zero pair %.2f kHz @DSD64)"
                         % (n, ORDER[n], ZPAIR[n]))
    ax[0].set_xlim(20, 96)
    ax[0].set_ylabel("dB re 1 Hz/FS$^2$")
    ax[0].set_title("JM21 local playback, silence track, All-To-DSD ON, "
                    "shaper sweep\nabsolute PSD")
    ax[0].grid(alpha=0.3)
    ax[0].legend(fontsize=8, loc="lower left")

    for n in sorted(D, reverse=True):
        ax[1].plot(ff / 1e3, norm[n], lw=1.4, color=cols[n],
                   label="shaper %d (order %d)" % (n, ORDER[n]))
    ax[1].set_xlim(20, 96)
    ax[1].set_xlabel("frequency (kHz)    observable band ends at 96 kHz")
    ax[1].set_ylabel("dB, normalised by each capture's own 20-96 kHz total")
    ax[1].set_title("same curves, one fixed normalisation rule (own 20-96 kHz RMS)\n"
                    "no best-gain or best-shift search anywhere")
    ax[1].grid(alpha=0.3)
    ax[1].legend(fontsize=8, loc="lower left")
    fig.tight_layout()
    p = os.path.join(TMP, "shaper_sweep.png")
    fig.savefig(p, dpi=130)
    print("\nwrote %s" % p)


if __name__ == "__main__":
    main()