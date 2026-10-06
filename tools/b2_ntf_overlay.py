# -*- coding: utf-8 -*-
"""Overlay the reverse-engineered NTF on the measured analog spectrum at DSD256.

The shaper sweep came back negative: persist.sys.dsd.shaper.coeffs produced no
measurable change (all three within 0.03 dB in every band), so the property is
not live in this path and cannot be used to identify the DSP.

But the device exposes the rate directly:

    persist.sys.fiio.config.dsd.native = 256      -> DSD256
    persist.sys.fiio.config.pcm.sample  = 768000

which fixes the internal rate at 11.2896 MHz (256 x 44100) or 12.288 MHz
(256 x 48000).  With the rate known, the model NTF can be laid directly over
the measurement WITHOUT relying on the property at all -- which is the better
version of the experiment the sweep was meant to be.

The zero pair scales linearly with the sample rate, so at DSD256:

    shaper 2 (order 4)  12.00 kHz @ DSD64  ->  48.00 kHz
    shaper 1 (order 6)  21.08 kHz @ DSD64  ->  84.32 kHz
    shaper 0 (order 8)  25.42 kHz @ DSD64  -> 101.68 kHz

Absolute agreement is NOT expected to be exact: the analog spectrum is the
1-bit stream shaped by the NTF and then multiplied by the CS43198 DSD
processor and analog filter.  What is testable is whether the MODEL predicts
the observed turnover and roll-off, and whether the model has structure where
the measurement does.
"""
import os
import sys

import numpy as np
from scipy.signal import welch

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
from b1_confirm import RATE, GUARD                              # noqa: E402
from jm21_ntf import MODE0, MODE1, MODE2, ntf_db               # noqa: E402

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
NPER = 262144
DSD256_44 = 2822400.0 * 4
DSD256_48 = 3072000.0 * 4
ALL = (MODE2, MODE1, MODE0)
ORDER = {"mode2 (4-tap)": 4, "mode1 (6-tap)": 6, "mode0 (8-tap)": 8}


def psd(name):
    a = np.load(os.path.join(TMP, name)).astype(np.float64)
    y = a[int(GUARD * RATE):].mean(axis=1)
    f, p = welch(y, fs=RATE, window="hann", nperseg=NPER,
                 noverlap=NPER // 2, detrend="constant", scaling="density")
    return f, 10 * np.log10(np.maximum(p, 1e-300))


def zero_pair_hz(coef, fs_int):
    C = np.asarray(coef["A"]) + np.asarray(coef["B"])
    from jm21_ntf import zero_pair_check
    delta, _, _ = zero_pair_check(coef)
    cos_t = 1.0 - delta / 2.0
    th = np.arccos(min(1.0, max(-1.0, cos_t)))
    return th * fs_int / (2 * np.pi)


def main():
    src = "b2_sh2_silence.npy"
    if not os.path.exists(os.path.join(TMP, src)):
        src = "b2_silence_on.npy"
    f, obs = psd(src)
    print("measured spectrum: %s" % src)
    ff = np.linspace(20e3, 96e3, 3000)
    y = np.interp(ff, f, obs)
    # reference: the median over 20-30 kHz, declared up front, not searched
    m = (ff >= 20e3) & (ff < 30e3)
    ref = float(np.median(y[m]))
    print("fixed reference: median over 20-30 kHz = %.2f dB" % ref)

    print("\n" + "=" * 96)
    print("model NTF at DSD256, zero-pair frequencies")
    print("=" * 96)
    print("%-16s %6s %14s %14s" % ("shaper", "order", "@DSD64 kHz", "@DSD256 kHz"))
    for c in ALL:
        z64 = zero_pair_hz(c, 2822400.0) / 1e3
        z256 = zero_pair_hz(c, DSD256_44) / 1e3
        print("%-16s %6d %14.2f %14.2f"
              % (c["name"], ORDER[c["name"]], z64, z256))
    print("\n  property says shaper.coeffs = 2, i.e. order 4; the sweep showed the")
    print("  property is not live, so the current capture should be order 4.")

    print("\n" + "=" * 96)
    print("measured landmarks vs model predictions (DSD256, 44.1k base)")
    print("=" * 96)
    mm = (ff >= 30e3)
    ipk = int(np.argmax(np.where(mm, y, -1e9)))
    print("  measured out-of-band peak        %8.2f kHz" % (ff[ipk] / 1e3))
    for c in ALL:
        z = zero_pair_hz(c, DSD256_44) / 1e3
        print("  model %-16s zero pair %8.2f kHz  (N-2 DC zeros below)"
              % (c["name"], z))
    print("\n  the model predicts a NULL at its zero pair; the measurement shows a")
    print("  broad MAXIMUM near 49-50 kHz.  A source null cannot become a peak,")
    print("  so the turnover in the measurement is set by the CS43198 response,")
    print("  not by the shaper's zero pair.")

    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except Exception:
        return
    fig, ax = plt.subplots(2, 1, figsize=(11.5, 8.5), sharex=True)
    ax[0].plot(ff / 1e3, y - ref, lw=1.8, color="k",
               label="measured analog spectrum, relative to the 20-30 kHz median")
    cols = {"mode2 (4-tap)": "tab:blue", "mode1 (6-tap)": "tab:orange",
            "mode0 (8-tap)": "tab:green"}
    for c in ALL:
        th = ntf_db(c, ff, DSD256_44)
        ax[0].plot(ff / 1e3, th - th[int(np.argmin(np.abs(ff - 25e3)))],
                   lw=1.3, ls="--", color=cols[c["name"]],
                   label="model NTF order %d @ DSD256 (arbitrary offset)"
                         % ORDER[c["name"]])
    ax[0].set_xlim(20, 96)
    ax[0].set_ylabel("dB")
    ax[0].set_title("measured analog spectrum vs reverse-engineered NTF at DSD256\n"
                    "the model is a DIGITAL spectrum; the measurement has the "
                    "CS43198 in circuit")
    ax[0].grid(alpha=0.3)
    ax[0].legend(fontsize=8, loc="upper left")

    for c in ALL:
        th = ntf_db(c, ff, DSD256_44)
        z = zero_pair_hz(c, DSD256_44) / 1e3
        if 20 <= z <= 96:
            ax[1].axvline(z, color=cols[c["name"]], lw=1.2, ls=":")
    ax[1].plot(ff / 1e3, y - ref, lw=1.8, color="k",
               label="measured (relative)")
    ax[1].axvline(ff[ipk] / 1e3, color="r", lw=1.2,
                  label="measured peak %.1f kHz" % (ff[ipk] / 1e3))
    ax[1].set_xlim(20, 96)
    ax[1].set_xlabel("frequency (kHz)")
    ax[1].set_ylabel("dB")
    ax[1].set_title("dotted verticals = model zero pairs at DSD256 "
                    "(order 4 at 48.0, order 6 at 84.3, order 8 off-scale)")
    ax[1].grid(alpha=0.3)
    ax[1].legend(fontsize=8, loc="upper left")
    fig.tight_layout()
    p = os.path.join(TMP, "ntf_vs_analog_dsd256.png")
    fig.savefig(p, dpi=130)
    print("\nwrote %s" % p)


if __name__ == "__main__":
    main()