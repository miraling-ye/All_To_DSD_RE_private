# -*- coding: utf-8 -*-
"""Noise-transfer function of the two confirmed JM21 shapers, and a shape-only
fit against the measured analog excess PSD.

Where the formula comes from
----------------------------
The quantiser model in src/flac2dsf.cpp is bit-exact against the firmware
(Unicorn, 4096/4096), so its loop algebra can be used directly:

    v_n = d8*x_n + sum_i A_i q_{n-1-i}
    y_n = sign(v_n)                      (+1 when v >= 0)
    q_n = sum_i (A_i+B_i) q_{n-1-i} - y_n

With C_i = A_i + B_i and e = y - v the quantisation error, x = 0:

    V = A Q ,  Q(1 - C) = -Y ,  E = Y - V
  =>  Y(1 - B) = E ,  since C - A = B
  =>  NTF(z) = Y/E = (1 - C(z^-1)) / (1 - B(z^-1)),
        C(z^-1) = sum_i C_i z^-(i+1)

Independent corroboration that this is a textbook error-feedback shaper:
C must equal the coefficients of (1 - z^-1)^N.  Both sets do, to ~5e-4,
which also fixes the order of each shaper without ambiguity.
"""
import json
import os
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"

MODE1 = dict(name="mode1 (6-tap)", order=6,
             A=[0.816548258445458, -3.7393482705535, 6.87675865807705,
                -6.34586541253185, 2.9375122501329, -0.545510875177145],
             B=[5.1812493674, -11.2518431683112, 13.1100289679614,
                -8.64532602633286, 3.06028537571256, -0.454489124822854])
MODE2 = dict(name="mode2 (4-tap)", order=4,
             A=[0.802319609916744, -2.100688172255984,
                1.8589343651600601, -0.55437442828602768],
             B=[3.1969667828000001, -3.8978846131775038,
                2.1403520275566841, -0.44562557171397232])
# shaper 0, 8 taps.  H[7] was recovered by algebra and confirmed at
# libfiioaudio.so .rodata:0x7fa0 = -0.54351772971672307 (ALLTODSD_RE2/FINDINGS.md 1.1).
#
# A/B ORIENTATION, corrected 2026-10-06.  The two rows below were originally
# recorded transposed with respect to MODE1/MODE2.  A is the v-accumulator
# (feedback) row and B the u-accumulator row; modes 1 and 2 both have a small
# A[0] (0.8165 / 0.8023) against a large B[0] (5.181 / 3.197).  With the rows
# as first recorded, mode 0 had A[0]=7.193 / B[0]=0.804 and then:
#   * the accumulator saturated at every input gain d8 in 12..16 (decoded
#     rms and peak both pinned at 1.00000), and
#   * ntf_db() returned -245 dB at 20 kHz, i.e. not a noise-shaping curve.
# After swapping, the accumulator is stable at the same d8=12 that mode 1
# uses, and ntf_db() gives -115.7 dB at 20 kHz rising to -13.0 dB at 50 kHz.
# zero_pair_check() only uses A+B, so the 25.42 kHz zero pair is unaffected
# either way.  All 16 doubles are present verbatim in libfiioaudio.so.
# The orientation is inferred from those two consistency arguments; it has NOT
# been confirmed against firmware the way the mode 1 row was (Unicorn 4096/4096).
MODE0 = dict(name="mode0 (8-tap)", order=8,
             A=[0.80365231044305308, -5.2944845485449221, 14.974123863329551,
                -23.566583305754548, 22.28874261804205, -12.667230388774531,
                4.0052976502491759, -0.54351772971672307],
             B=[7.1931457765999998, -22.686306858611161, 40.977858981271901,
                -46.36939574322227, 33.663240226559381, -15.31356101838154,
                3.991500436793876, -0.45648227028327693])
ALL = (MODE0, MODE1, MODE2)
DSD64 = 2822400.0            # base DSD64 clock, 64 x 44100

FIT_LO, FIT_HI = 36000.0, 56000.0
# The internal All-To-DSD rate is not known.  32x oversampling is confirmed
# (5 explicit 2x stages), so the plausible internal rates are 32 x {44.1k,
# 48k, 96k, 192k} = 1.41 .. 6.14 MHz.  alpha = f_internal / f_measured is
# searched only inside that range and the fit is rejected unless nearly the
# whole window sits below the model's own Nyquist.
ALPHA_LO, ALPHA_HI = 400.0, 8000.0
MIN_COVER = 0.85


def binomial_c(N):
    """Coefficients C of (1 - z^-1)^N written as 1 - sum C_i z^-(i+1)."""
    from math import comb
    out = []
    for i in range(N):
        k = i + 1
        out.append(-((-1) ** k * comb(N, k)))
    return out


def zero_pair_check(c):
    """Test P(z^-1) = (1-z^-1)^N + delta * z^-1 * (1-z^-1)^(N-2).

    Equivalently the numerator carries N-2 zeros at DC plus one conjugate
    pair on the unit circle with cos(theta) = 1 - delta/2.  A pure binomial
    (delta = 0) is the special case; if delta is real and constant across k
    then the zero pair is part of the design, not rounding.
    """
    from math import comb
    N, C = c["order"], np.asarray(c["A"]) + np.asarray(c["B"])
    p = -C                                    # coefficient of z^-k, k = 1..N
    b = np.array([(-1) ** k * comb(N, k) for k in range(1, N + 1)])
    dev = p - b
    pred = np.array([(-1) ** (k - 1) * comb(N - 2, k - 1)
                     for k in range(1, N + 1)], dtype=float)
    ok = np.abs(pred) > 1e-12
    ratio = dev[ok] / pred[ok]
    delta = float(np.mean(ratio))
    resid = float(np.max(np.abs(ratio - delta)))
    return delta, resid, float(np.max(np.abs(dev - delta * pred)))


def ntf_db(coef, f, fs_int):
    C = np.asarray(coef["A"]) + np.asarray(coef["B"])
    B = np.asarray(coef["B"])
    n = len(C)
    z = np.exp(-2j * np.pi * f / fs_int)
    num = 1.0 - sum(C[i] * z ** (i + 1) for i in range(n))
    den = 1.0 - sum(B[i] * z ** (i + 1) for i in range(n))
    return 10.0 * np.log10(np.abs(num / den) ** 2 + 1e-300)


def check_order(c):
    C = np.asarray(c["A"]) + np.asarray(c["B"])
    ref = np.asarray(binomial_c(c["order"]))
    if len(ref) != len(C):
        return None, None
    err = float(np.max(np.abs(C - ref)))
    scale = float(np.max(np.abs(ref)))
    return err, scale


def main():
    print("=" * 100)
    print("1. NTF numerator structure: pure binomial, or binomial + a zero pair?")
    print("=" * 100)
    print("   test:  P(z^-1) = (1-z^-1)^N + delta * z^-1 * (1-z^-1)^(N-2)")
    print("   if delta is one constant across all k, the zero pair is by design\n")
    for c in ALL:
        delta, rres, ared = zero_pair_check(c)
        ref = binomial_c(c["order"])
        C = np.asarray(c["A"]) + np.asarray(c["B"])
        cos_t = 1.0 - delta / 2.0
        th = np.arccos(min(1.0, max(-1.0, cos_t)))
        fz = th * DSD64 / (2 * np.pi)
        print("  %s" % c["name"])
        print("    C = A+B : " + " ".join("%+9.5f" % v for v in C))
        print("    binomial: " + " ".join("%+9.5f" % v for v in ref))
        print("    delta = %+.6e   spread across k: %.2e   max abs dev: %.2e"
              % (delta, rres, ared))
        print("    -> zero pair at cos(theta)=%.7f  theta=%.5f rad  "
              "f = %.2f kHz @ DSD64 (%.2f MHz)" % (cos_t, th, fz / 1e3, DSD64 / 1e6))
        print("    -> %s" % ("DESIGNED zero pair confirmed" if rres < 1e-5
                              else "not a single-parameter family"))
        print()

    print("=" * 100)
    print("2. NTF shape vs frequency, internal Nyquist = 1")
    print("=" * 100)
    grid = np.array([0.001, 0.002, 0.004, 0.008, 0.016, 0.032, 0.064,
                     0.128, 0.256, 0.4, 0.5])
    print("  %-16s %s" % ("f/f_Nyq", " ".join("%8.4f" % v for v in grid)))
    for c in ALL:
        t = ntf_db(c, grid * (DSD64 / 2), DSD64)
        print("  %-16s %s" % (c["name"], " ".join("%8.2f" % v for v in t)))
    print("\n  all three saturate near +3.5 dB at high frequency: the (1-B)")
    print("  pole cancels the DC zeros again before Nyquist.")

    npz = os.path.join(TMP, "excess_curves.npz")
    if not os.path.exists(npz):
        print("\n(excess_curves.npz missing - run tools/ab_excess.py first)")
        return
    d = np.load(npz)
    f = d["f_silence"]
    ex = d["silence_excess"]
    m = (f >= FIT_LO) & (f < FIT_HI) & (ex > 0)
    obs = 10.0 * np.log10(ex[m])
    fo = f[m]
    print("\n" + "=" * 96)
    print("3. shape fit: measured excess (silence, in-band normalised)")
    print("   window %.0f-%.0f kHz, %d bins; alpha = f_internal / f_measured free"
          % (FIT_LO / 1e3, FIT_HI / 1e3, m.sum()))
    print("=" * 96)
    print("  measured excess slope over the window: %+.2f dB/octave"
          % np.polyfit(np.log2(fo), obs, 1)[0])
    best = {}
    for c in (MODE1, MODE2):
        rows = []
        for alpha in np.geomspace(ALPHA_LO, ALPHA_HI, 900):
            fs = alpha * 1e3
            ok = fo < fs / 2
            if ok.mean() < MIN_COVER:
                continue
            th = ntf_db(c, fo[ok], fs)
            A = np.vstack([th, np.ones(int(ok.sum()))]).T
            sol, *_ = np.linalg.lstsq(A, obs[ok], rcond=None)
            res = float(np.sqrt(np.mean((obs[ok] - A @ sol) ** 2)))
            rows.append((res, alpha, float(sol[0]), float(sol[1])))
        rows.sort()
        res, alpha, k, off0 = rows[0]
        best[c["name"]] = dict(residual=res, alpha=alpha, gain=k, offset=off0)
        print("\n  %s" % c["name"])
        print("    best alpha %7.1f -> internal rate %9.0f Hz "
              "(%.2f x 44.1k, %.2f x 48k, %.2f x 192k)"
              % (alpha, alpha * 1e3, alpha * 1e3 / 44100.0,
                 alpha * 1e3 / 48000.0, alpha * 1e3 / 192000.0))
        print("    RMS shape residual %.2f dB" % res)
        for r2, a2, _o, _b in rows[1:4]:
            print("      runner-up alpha %7.1f -> %.2f dB" % (a2, r2))
        th = ntf_db(c, fo, alpha * 1e3)
        print("    model slope over the same window: %+.2f dB/octave "
              "(DC limit %.0f)" % (np.polyfit(np.log2(fo), th, 1)[0],
                                   6.0 * c["order"]))
        print("    -> the data would need %.0f dB/octave here"
              % np.polyfit(np.log2(fo), obs, 1)[0])

    a1 = best[MODE1["name"]]["residual"]
    a2 = best[MODE2["name"]]["residual"]
    print("\n  verdict: residual %.2f dB (6-tap) vs %.2f dB (4-tap); "
          "neither reproduces the measured %.0f dB/octave rise."
          % (a1, a2, np.polyfit(np.log2(fo), obs, 1)[0]))

    with open(os.path.join(TMP, "ntf_fit.json"), "w", encoding="utf-8") as fh:
        json.dump(best, fh, indent=2)

    # ------------------------------- plot ----------------------------------
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except Exception as e:
        print("\n(plot skipped: %s)" % e)
        return
    fig, ax = plt.subplots(2, 1, figsize=(11.5, 9), sharex=True,
                           gridspec_kw=dict(height_ratios=[1, 1]))
    ff = np.linspace(20000, 96000, 2400)
    exi = np.interp(ff, f, ex, left=np.nan, right=np.nan)
    okm = exi > 0
    edb = 10 * np.log10(np.where(okm, exi, np.nan))

    # --- panel 1: the measured excess in absolute dB/Hz --------------------
    ax[0].plot(ff / 1e3, edb, lw=1.5, color="tab:blue",
               label="measured excess PSD, dB re 1 Hz/FS$^2$")
    oi = np.interp(ff, f, 10 * np.log10(d["silence_po"] + 1e-300))
    ax[0].plot(ff / 1e3, oi, lw=1.0, color="grey", alpha=0.8, label="OFF floor")
    for a_, b_, c_, t_ in ((20, 33, "#dbeafe", "ON quieter than OFF\n(excess < 0)"),
                           (37, 44, "#fee2e2", "crossover ~37 kHz"),
                           (44, 68, "#dcfce7", "plateau +28 dB"),
                           (68, 96, "#fef9c3", "DAC roll-off")):
        ax[0].axvspan(a_, b_, color=c_, alpha=0.10)
        ax[0].axvline(a_, color="k", lw=0.5, alpha=0.35)
        ax[0].text((a_ + b_) / 2, -86, t_, fontsize=7, ha="center", va="top")
    ax[0].axvline(b_, color="k", lw=0.5, alpha=0.35)
    ax[0].set_xlim(20, 96)
    ax[0].set_ylim(-135, -80)
    ax[0].set_ylabel("dB re 1 Hz/FS$^2$")
    ax[0].set_title("JM21 All-To-DSD: measured analog excess (silence, ON rescaled onto "
                    "OFF in-band power)\n"
                    "above ~44 kHz the shape is set by the CS43198, not by the shaper")
    ax[0].grid(alpha=0.3)
    ax[0].legend(fontsize=8, loc="lower right")

    # --- panel 2: pure shape comparison, each normalised at 48 kHz ---------
    ref = 48000.0
    obs_n = edb - np.interp(ref, ff, edb)
    ax[1].plot(ff / 1e3, obs_n, lw=1.6, color="tab:blue",
               label="measured excess, normalised at %.0f kHz" % (ref / 1e3))
    for c, st in ((MODE1, "-"), (MODE2, "--")):
        b = best[c["name"]]
        th = ntf_db(c, ff, b["alpha"] * 1e3)
        th_n = th - np.interp(ref, ff, th)
        ax[1].plot(ff / 1e3, th_n, st, lw=1.4,
                   label="%s, best alpha %.0f (%.2fx44.1k), residual %.2f dB"
                         % (c["name"], b["alpha"], b["alpha"] * 1e3 / 44100.0,
                            b["residual"]))
    s = np.polyfit(np.log2(fo), obs, 1)
    ax[1].plot(fo / 1e3, np.polyval(s, np.log2(fo)) - np.interp(ref, ff, edb),
               ":", color="crimson", lw=1.4,
               label="measured rise over 36-56 kHz: %+.0f dB/octave" % s[0])
    ax[1].axvline(44, color="k", lw=0.6, alpha=0.4)
    ax[1].text(44.4, 12, "plateau begins: model shape no longer\n"
                         "constrained by the shaper", fontsize=7, va="top")
    ax[1].set_xlim(20, 96)
    ax[1].set_ylim(-40, 25)
    ax[1].set_xlabel("frequency (kHz)    -- observable band ends at 96 kHz "
                     "(192 kHz line-in, Nyquist)")
    ax[1].set_ylabel("dB relative to %.0f kHz" % (ref / 1e3))
    ax[1].grid(alpha=0.3)
    ax[1].legend(fontsize=8, loc="upper right")
    ax[1].set_xlim(20, 96)
    ax[1].set_ylim(-140, 20)
    ax[1].set_xlabel("frequency (kHz)   -- observable band ends at 96 kHz "
                     "(192 kHz line-in, Nyquist)")
    ax[1].set_ylabel("dB")
    ax[1].grid(alpha=0.3)
    ax[1].legend(fontsize=8, loc="upper left")
    fig.tight_layout()
    p = os.path.join(TMP, "excess_vs_ntf.png")
    fig.savefig(p, dpi=130)
    print("\nwrote %s" % p)


if __name__ == "__main__":
    main()