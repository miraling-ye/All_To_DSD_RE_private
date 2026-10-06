# -*- coding: utf-8 -*-
"""Plot the idle (silence vs silence) OFF/ON comparison.

The tone-present curves are not plotted on purpose: excluding the 1 kHz tone
and its harmonics needs notches at 1/2/3/4/5 kHz, and interpolating across
those notches produces spikes that dominate the y-axis.  The idle pair has no
signal at all, so it is both the cleanest and the most informative view.
"""
import os
import sys

import numpy as np
from scipy.signal import welch

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
from b1_confirm import RATE, GUARD                            # noqa: E402

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
NPER = 262144
TONE_GAIN_DB = 2.68          # coherent 1 kHz gain, OFF -> ON


def psd(name):
    a = np.load(os.path.join(TMP, name)).astype(np.float64)
    y = a[int(GUARD * RATE):].mean(axis=1)
    f, p = welch(y, fs=RATE, window="hann", nperseg=NPER,
                 noverlap=NPER // 2, detrend="constant", scaling="density")
    return f, 10 * np.log10(np.maximum(p, 1e-300))


def band(f, db, lo, hi):
    m = (f >= lo) & (f < min(hi, RATE / 2))
    return float(10 * np.log10(np.sum(10 ** (db[m] / 10.0))))


def main():
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    f, d_off = psd("b2_silence_off.npy")
    _, d_on = psd("b2_silence_on.npy")
    ff = np.linspace(20e3, 96e3, 2400)
    y_off = np.interp(ff, f, d_off)
    y_on = np.interp(ff, f, d_on)
    diff = y_on - y_off

    fig, ax = plt.subplots(2, 1, figsize=(11.5, 8.5), sharex=True)

    ax[0].plot(ff / 1e3, y_off, lw=1.6, label="All-To-DSD OFF, idle")
    ax[0].plot(ff / 1e3, y_on, lw=1.6, label="All-To-DSD ON, idle")
    ax[0].axvline(20, color="k", lw=0.6, alpha=0.4)
    ax[0].axvline(96, color="k", lw=0.6, alpha=0.4)
    ax[0].set_xlim(20, 96)
    ax[0].set_ylim(min(y_off.min(), y_on.min()) - 4,
                   max(y_off.max(), y_on.max()) + 4)
    ax[0].set_ylabel("dB re 1 Hz/FS")
    ax[0].set_title("JM21 local playback, idle (silence track): All-To-DSD OFF vs ON\n"
                    "no signal present, so nothing is contaminated by the tone")
    ax[0].grid(alpha=0.3)
    ax[0].legend(fontsize=9, loc="lower left")

    ax[1].plot(ff / 1e3, diff, lw=1.6, color="crimson", label="ON - OFF")
    ax[1].axvspan(20, 20, color="#dbeafe", alpha=0.3)
    ax[1].axvspan(20, 44, color="#fee2e2", alpha=0.25)
    ax[1].axvspan(44, 96, color="#fef9c3", alpha=0.25)
    ax[1].axhline(0, color="k", lw=0.7)
    ax[1].axhline(TONE_GAIN_DB, color="g", lw=1.1, ls="--",
                  label="+%.2f dB, the broadband gain All-To-DSD applies"
                        % TONE_GAIN_DB)
    ax[1].set_xlim(20, 96)
    ax[1].set_ylim(diff.min() - 4, diff.max() + 6)
    ax[1].set_xlabel("frequency (kHz)    observable band ends at 96 kHz "
                     "(192 kHz line-in, Nyquist)")
    ax[1].set_ylabel("dB")
    ax[1].set_title("flat near the gain line in band = no in-band noise shaping;\n"
                    "large and rising out of band = the 1-bit transport")
    ax[1].grid(alpha=0.3)
    ax[1].legend(fontsize=9, loc="upper left")
    fig.tight_layout()
    p = os.path.join(TMP, "local_idle_off_on.png")
    fig.savefig(p, dpi=130)
    print("wrote %s" % p)

    print("\nidle band table (dB re 1 Hz/FS, integrated)")
    print("%-10s %10s %10s %9s" % ("band", "OFF", "ON", "delta"))
    for lab, lo, hi in [("20-20k", 20, 20000), ("20-250", 20, 250),
                        ("250-1k", 250, 1000), ("1k-4k", 1000, 4000),
                        ("4k-8k", 4000, 8000), ("8k-16k", 8000, 16000),
                        ("16k-20k", 16000, 20000), ("20-30k", 20000, 30000),
                        ("30-44k", 30000, 44000), ("44-60k", 44000, 60000),
                        ("60-80k", 60000, 80000), ("80-96k", 80000, 96000)]:
        a = band(f, d_off, lo, hi)
        b = band(f, d_on, lo, hi)
        print("%-10s %10.2f %10.2f %+9.2f" % (lab, a, b, b - a))

    ib_o = band(f, d_off, 20, 20000)
    ib_n = band(f, d_on, 20, 20000)
    print("\nin-band idle, gain-normalised: %+.2f dB  (%.2f - %.2f)"
          % (ib_n - ib_o - TONE_GAIN_DB, ib_n, ib_o))


if __name__ == "__main__":
    main()