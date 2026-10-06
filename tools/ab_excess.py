# -*- coding: utf-8 -*-
"""All-To-DSD excess PSD on the JM21 analog capture.

What the data forced us to change
---------------------------------
1.  There is NO usable 1 kHz fundamental in the captures.  The strongest
    bin inside 900-1100 Hz wanders between 921 and 1022 Hz from file to
    file and shows only 11-15 dB SNR, which is exactly the expected
    extreme-value statistic of a noise-like spectrum over that many bins.
    The silence captures show peaks of the same order.  Any earlier
    "fundamental gain" number measured the maximum noise bin and has been
    withdrawn.  Normalisation therefore uses in-band power with the tone
    region notched out, not a fundamental.

2.  The -60 dBFS pair is effectively a silence pair: relative to its own
    silence capture the 985-1015 Hz band moves by only +2.2 dB (OFF) and
    +0.02 dB (ON), so the tone sits ~15 dB below the active noise floor.
    The -6 dBFS pair does carry a real tone (+53 dB in the narrow band);
    its broadband overload is common to OFF and ON and cancels in the
    difference, which is why both pairs are analysed.

3.  Difference is taken in LINEAR POWER, never in dB, and ON is first
    rescaled so its in-band power matches OFF:

        P_excess(f) = max(P_ON_norm(f) - P_OFF(f), 0)

4.  Observable band is 20-96 kHz only (192 kHz line-in, Nyquist 96 kHz).
    Nothing above 96 kHz was measured and no claim is made about it.

5.  Bands are split so the CS43198 reconstruction filter does not
    contaminate the shaper-order estimate:
        20-20 kHz   in-band: does the shaper help?
        30-50 kHz   the rise: the discriminative window
        50-96 kHz   dominated by DAC filter roll-off, NOT the shaper
"""
import json
import os
import sys

import numpy as np
from scipy.signal import welch

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
RATE = 192000.0
NYQ = RATE / 2.0
GUARD = 1.0
NPER = 262144
FIT_LO, FIT_HI = 30000.0, 50000.0
NOTCH = (940.0, 1060.0)          # tone region excluded from the reference

BANDS = [(20, 20000), (20000, 30000), (30000, 40000), (40000, 50000),
         (50000, 60000), (60000, 80000), (80000, 96000)]

PAIRS = [
    ("-60 dBFS", "off_1k_-60dBFS.npy", "on_1k_-60dBFS.npy"),
    ("-6 dBFS", "off_1k_-6dBFS.npy", "cap_1k.npy"),
]
SIL = ("silence", "off_silence.npy", "cap_silence.npy")


def load_mono(name):
    a = np.load(os.path.join(TMP, name)).astype(np.float64)
    return a[int(GUARD * RATE):].mean(axis=1)


def psd(x):
    f, p = welch(x, fs=RATE, window="hann", nperseg=NPER,
                 noverlap=NPER // 2, detrend="constant",
                 scaling="density", return_onesided=True)
    return f, p


def db(p):
    return 10.0 * np.log10(np.maximum(p, 1e-300))


def inband_ref(f, p):
    """20-20 kHz power with the tone region notched out."""
    m = (f >= 20) & (f < 20000)
    m &= ~((f > NOTCH[0]) & (f < NOTCH[1]))
    return float(p[m].sum())


def band_pow(f, p, lo, hi):
    m = (f >= lo) & (f < min(hi, NYQ))
    if lo < 20000:
        m &= ~((f > NOTCH[0]) & (f < NOTCH[1]))
    return float(p[m].sum()) if m.any() else float("nan")


def slope_dboct(f, y_db, lo, hi):
    m = (f >= lo) & (f < hi) & np.isfinite(y_db)
    if m.sum() < 8:
        return float("nan"), float("nan")
    x = np.log2(f[m])
    a, b = np.polyfit(x, y_db[m], 1)
    return float(a), float(np.sqrt(np.mean((y_db[m] - (a * x + b)) ** 2)))


def analyse(tag, fo, po, fn, pn, scale):
    pn_n = pn * scale
    excess = np.clip(pn_n - po, 0.0, None)
    on_g = inband_ref(fn, pn) - inband_ref(fn, po)
    return dict(
        label=tag,
        inband_gain_db=10.0 * np.log10(scale),
        inband_excess_db=db(band_pow(fo, excess, 20, 20000)),
        slope_excess=slope_dboct(fo, db(excess), FIT_LO, FIT_HI),
        slope_off=slope_dboct(fo, db(po), FIT_LO, FIT_HI),
        slope_on_norm=slope_dboct(fo, db(pn_n), FIT_LO, FIT_HI),
        total_excess=db(band_pow(fo, excess, 20, 96000)),
    )


def main():
    out = {}
    print("=" * 96)
    print("All-To-DSD excess PSD - linear-power subtraction, ON rescaled onto OFF in-band power")
    print("observable band 20-96 kHz (192 kHz line-in)")
    print("=" * 96)

    for tag, foff, fon in PAIRS + [SIL]:
        xo, xn = load_mono(foff), load_mono(fon)
        f, po = psd(xo)
        f2, pn = psd(xn)
        if len(f) != len(f2):                       # common grid for differencing
            pn = np.interp(f, f2, pn, left=0.0, right=0.0)
        ref_o, ref_n = inband_ref(f, po), inband_ref(f, pn)
        scale = ref_o / ref_n
        r = analyse(tag, f, po, f, pn, scale)
        excess = np.clip(pn * scale - po, 0.0, None)
        out[tag] = dict(f=f, po=po, pn_n=pn * scale, excess=excess,
                         rms_off=20 * np.log10(np.sqrt(np.mean(xo ** 2))),
                         rms_on=20 * np.log10(np.sqrt(np.mean(xn ** 2))))
        print("\n--- %s" % tag)
        print("    total RMS     OFF %7.2f dBFS   ON %7.2f dBFS   -> %+6.2f dB"
              % (out[tag]["rms_off"], out[tag]["rms_on"],
                 out[tag]["rms_on"] - out[tag]["rms_off"]))
        print("    in-band gain used for normalisation : %+.2f dB" % r["inband_gain_db"])
        print("    in-band 20-20k excess               : %+.2f dB" % r["inband_excess_db"])
        print("    slope 30-50 kHz  OFF %+7.2f | ON_norm %+7.2f | excess %+7.2f dB/oct"
              % (r["slope_off"][0], r["slope_on_norm"][0], r["slope_excess"][0]))

    print("\n" + "=" * 96)
    print("excess PSD by band, dB re 1 (Hz/FS^2)")
    print("=" * 96)
    for tag, _, _ in PAIRS + [SIL]:
        d = out[tag]
        f = d["f"]
        print("\n  [%s]" % tag)
        print("    %-12s %11s %11s %11s %11s" %
              ("band", "OFF", "ON_norm", "excess", "excess-OFF"))
        for lo, hi in BANDS:
            a = db(band_pow(f, d["po"], lo, hi))
            b = db(band_pow(f, d["pn_n"], lo, hi))
            e = db(band_pow(f, d["excess"], lo, hi))
            o = db(band_pow(f, d["po"], lo, hi))
            print("    %-12s %11.2f %11.2f %11.2f %+11.2f"
                  % ("%d-%dk" % (lo // 1000, min(hi, 96000) // 1000), a, b, e, e - o))

    print("\n" + "=" * 96)
    print("is the excess input-driven?  -6 dBFS vs silence vs -60 dBFS")
    print("=" * 96)
    f = out["silence"]["f"]
    m = (f >= 25000) & (f < 96000)
    ref = int(np.argmin(np.abs(f - 40000.0)))
    shapes = {}
    for tag in ("silence", "-60 dBFS", "-6 dBFS"):
        e = out[tag]["excess"]
        if e[ref] <= 0:
            print("    %-10s : no positive excess at the reference" % tag)
            continue
        shapes[tag] = db(e[m]) - db(e[ref])
        print("    %-10s : excess at 40 kHz = %7.2f dB, shape span 25-96 kHz = %6.2f dB"
              % (tag, db(np.array([e[ref]])), float(np.nanmax(shapes[tag]) - np.nanmin(shapes[tag]))))
    if "silence" in shapes and "-60 dBFS" in shapes:
        d = shapes["silence"] - shapes["-60 dBFS"]
        print("\n    silence vs -60 dBFS shape RMS difference : %.2f dB"
              % float(np.sqrt(np.nanmean(d ** 2))))
    if "silence" in shapes and "-6 dBFS" in shapes:
        d = shapes["silence"] - shapes["-6 dBFS"]
        print("    silence vs -6 dBFS  shape RMS difference : %.2f dB"
              % float(np.sqrt(np.nanmean(d ** 2))))

    np.savez(os.path.join(TMP, "excess_curves.npz"),
             **{("f_" + k.replace(" ", "_").replace("-", "m")): v["f"] for k, v in out.items()},
             **{(k + "_" + s).replace(" ", "_").replace("-", "m"): v[s]
                for k, v in out.items() for s in ("po", "pn_n", "excess")})
    with open(os.path.join(TMP, "excess_summary.json"), "w", encoding="utf-8") as fh:
        json.dump({k: {kk: vv for kk, vv in v.items() if kk != "f"}
                   for k, v in out.items()}, fh, indent=2, default=float)
    print("\nsaved excess_curves.npz + excess_summary.json")


if __name__ == "__main__":
    main()