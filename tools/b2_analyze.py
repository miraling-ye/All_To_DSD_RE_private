# -*- coding: utf-8 -*-
"""Local-playback OFF/ON analysis: the first measurement that is actually a
counterpart of the reverse-engineered 0x19d90.

Why this file and not the round-36 excess analysis: in USB DAC mode
get_alltodsd_config() forces All-To-DSD off (sys.usb.config == uac2) and the
audio path is served by /system/bin/fiiouac, so those captures measured a
different component entirely.  Local playback goes through
audio.primary.bengal -> libfiioaudio -> get_alltodsd_data -> 0x1305c ->
get_pcm2dsd_data, which is the chain the model models.

Three metrics, in the order they matter:

  1. the 1 kHz tone, by known-frequency coherent detection (never by
     argmax over a band -- that mistake produced the withdrawn "+3.58 dB
     fundamental gain" of round 35)
  2. 20-20 kHz noise, each state baselined against ITS OWN silence capture:
         P_active(f) = max(P_level(f) - P_silence(f), 0)
     then ON vs OFF after rescaling ON by the tone-power ratio.  The sign of
     the in-band number is the whole question.
  3. 30-96 kHz out-of-band, where the expected transport shows up.  No
     shaper-order inference is attempted: the CS43198 DSD processor and
     analog filter are in circuit and roll off from roughly 50 kHz.
"""
import json
import os
import sys

import numpy as np
from scipy.signal import welch

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
from b1_confirm import metrics, grade, RATE, GUARD  # noqa: E402

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
NPER = 262144                      # 1.365 s, ~1.4 Hz resolution; same as b1
INBAND = (20.0, 20000.0)
BANDS = [("20-250", 20, 250), ("250-1k", 250, 1000), ("1k-4k", 1000, 4000),
         ("4k-8k", 4000, 8000), ("8k-16k", 8000, 16000),
         ("16k-20k", 16000, 20000),
         ("30-44k", 30000, 44000), ("44-60k", 44000, 60000),
         ("60-80k", 60000, 80000), ("80-96k", 80000, 96000)]
TONE_GUARD = 100.0
# A +-25 Hz guard around 1 kHz is NOT enough.  The Welch main lobe and the
# tone's own harmonics at 2/3/4/5 kHz land inside 250-1k and 1k-4k, so the
# "active noise" of those two bands was really the tone itself.  Guard the
# tone and its first five harmonics so the in-band numbers are about noise.
NOTCH = [(1000.0 * k - TONE_GUARD, 1000.0 * k + TONE_GUARD)
         for k in range(1, 6) if 1000.0 * k + TONE_GUARD < 20000]


def psd(path):
    a = np.load(path).astype(np.float64)
    y = a[int(GUARD * RATE):].mean(axis=1)
    f, p = welch(y, fs=RATE, window="hann", nperseg=NPER,
                 noverlap=NPER // 2, detrend="constant", scaling="density")
    return f, p


def band(f, p, lo, hi):
    m = (f >= lo) & (f < min(hi, RATE / 2))
    if lo < 20000:
        for a, b in NOTCH:
            m &= ~((f > a) & (f < b))
    return float(p[m].sum()) if m.any() else float("nan")


def main():
    have = {st: {tg: os.path.join(TMP, "b2_%s_%s.npy" % (tg, st))
                 for tg in ("silence", "m15dBFS", "m20dBFS", "m25dBFS", "m30dBFS")}
            for st in ("off", "on")}
    have = {st: {k: v for k, v in d.items() if os.path.exists(v)}
            for st, d in have.items()}
    for st in ("off", "on"):
        print("  %s captures: %s" % (st.upper(), sorted(have[st])))

    print("\n" + "=" * 100)
    print("metric 1 -- coherent 1 kHz tone (known frequency, no search)")
    print("=" * 100)
    print("%-12s %-4s %8s %8s %10s %9s %8s %8s  %s"
          % ("track", "st", "peak dB", "rms dB", "tone dB", "phase", "margin",
             "clip%", "grade"))
    M = {}
    for st in ("off", "on"):
        for tg in sorted(have[st], key=lambda s: (s != "silence", s)):
            if tg == "silence":
                continue
            m = metrics(have[st][tg])
            g, why = grade(m)
            M[(st, tg)] = m
            print("%-12s %-4s %8.2f %8.2f %10.2f %9.1f %8.1f %8.4f  %s%s"
                  % (tg, st, m["peak_db"], m["rms_db"], m["tone_db"],
                     m["tone_phase"], m["tone_margin"], m["clip_rate"] * 100,
                     g, ("  <- " + "; ".join(why)) if why else ""))

    tg = "m15dBFS"
    if ("off", tg) in M and ("on", tg) in M:
        mo, mn = M[("off", tg)], M[("on", tg)]
        gp = 10 * np.log10(mn["tone_pow"] / mo["tone_pow"])
        print("\n  tone gain ON/OFF at %s: %+.2f dB (power ratio %.4f)"
              % (tg, gp, mn["tone_pow"] / mo["tone_pow"]))
        print("  usable as the normalisation reference: %s"
              % ("yes" if mo["tone_margin"] >= 20 and mn["tone_margin"] >= 20
                 else "NO - one side has a weak reference"))

    print("\n" + "=" * 100)
    print("metric 1b -- IDLE comparison, silence vs silence (no tone at all,")
    print("           so nothing can be contaminated by the signal)")
    print("=" * 100)
    if "silence" in have["off"] and "silence" in have["on"]:
        fo, po = psd(have["off"]["silence"])
        fn, pn = psd(have["on"]["silence"])
        print("  %-10s %10s %10s %10s" % ("band", "OFF", "ON", "delta"))
        for lab, lo, hi in BANDS:
            a = band(fo, po, lo, hi)
            b = band(fn, pn, lo, hi)
            print("  %-10s %10.2f %10.2f %+10.2f"
                  % (lab, 10 * np.log10(a), 10 * np.log10(b),
                     10 * np.log10(b / a)))
        io_ = band(fo, po, *INBAND)
        io_n = band(fn, pn, *INBAND)
        print("\n  idle in-band 20-20 kHz: OFF %.2f dB, ON %.2f dB, delta %+.2f dB"
              % (10 * np.log10(io_), 10 * np.log10(io_n),
                 10 * np.log10(io_n / io_)))
        print("  (no tone normalisation is possible here: there is no tone, so")
        print("   this includes whatever broadband gain All-To-DSD applies)")

    print("\n" + "=" * 100)
    print("metric 2 -- 20-20 kHz noise, each state baselined on its own silence")
    print("        P_active(f) = max(P_level(f) - P_silence(f), 0)")
    print("=" * 100)
    rows = []
    for st in ("off", "on"):
        if "silence" not in have[st]:
            continue
        fs, ps = psd(have[st]["silence"])
        levels = [t for t in have[st] if t != "silence"]
        if not levels:
            continue
        print("\n  [%s]  silence floor rms-equivalent over 20-20 kHz: %.2f dB"
              % (st.upper(), 10 * np.log10(band(fs, ps, *INBAND))))
        print("    %-12s %12s %12s %12s %12s"
              % ("track", "20-250", "250-1k", "1k-4k", "4k-8k"))
        for t in levels:
            f, p = psd(have[st][t])
            if len(p) != len(ps):
                continue
            ex = np.clip(p - ps, 0.0, None)
            cells = [10 * np.log10(band(f, ex, lo, hi)) for _, lo, hi in BANDS[:4]]
            print("    %-12s %12.2f %12.2f %12.2f %12.2f"
                  % (t, *cells))
            rows.append((st, t, f, ex, p))

    print("\n" + "=" * 100)
    print("metric 2b -- ON vs OFF of the silence-baselined active noise,")
    print("          after rescaling ON by the coherent tone-power ratio")
    print("=" * 100)
    idx = {}
    for st, t, f, ex, p in rows:
        idx[(st, t)] = (f, ex)
    common = [t for t in ("m15dBFS", "m20dBFS", "m25dBFS", "m30dBFS")
              if ("off", t) in idx and ("on", t) in idx]
    if ("off", tg) in M and ("on", tg) in M and common:
        gain = 10 ** (10 * np.log10(M[("on", tg)]["tone_pow"] /
                                     M[("off", tg)]["tone_pow"]) / 10)
        print("  ON rescaled by tone-power ratio %.4f (%+.2f dB)"
              % (gain, 10 * np.log10(gain)))
        print("\n  %-10s %10s %10s %12s  %s"
              % ("track", "in-band d", "delta d", "out-band d", "verdict"))
        for t in common:
            f, exo = idx[("off", t)]
            _, exn = idx[("on", t)]
            ib_o = band(f, exo, *INBAND)
            ib_n = band(f, exn * gain, *INBAND)
            ob_o = sum(band(f, exo, lo, hi) for _, lo, hi in BANDS[6:])
            ob_n = sum(band(f, exn * gain, lo, hi) for _, lo, hi in BANDS[6:])
            d = 10 * np.log10(ib_n / ib_o) if ib_o > 0 else float("nan")
            print("  %-10s %10.2f %+10.2f %12.2f  %s"
                  % (t, 10 * np.log10(ib_o), d, 10 * np.log10(ob_n / ob_o),
                     "IN-BAND WORSE" if d > 0.5 else
                     ("IN-BAND BETTER" if d < -0.5 else "no in-band change")))

        print("\n  per-sub-band delta for %s (dB, ON_norm vs OFF):" % tg)
        print("    %-10s %10s %10s %10s" % ("band", "OFF", "ON_norm", "delta"))
        f, exo = idx[("off", tg)]
        _, exn = idx[("on", tg)]
        for lab, lo, hi in BANDS:
            a = band(f, exo, lo, hi)
            b = band(f, exn * gain, lo, hi)
            print("    %-10s %10.2f %10.2f %+10.2f"
                  % (lab, 10 * np.log10(a), 10 * np.log10(b),
                     10 * np.log10(b / a)))

    print("\n" + "=" * 100)
    print("metric 3 -- 30-96 kHz, out-of-band (no shaper-order inference here:")
    print("          the CS43198 DSD processor rolls off from roughly 50 kHz)")
    print("=" * 100)
    for t in common:
        f, exo = idx[("off", t)]
        _, exn = idx[("on", t)]
        print("\n  %s" % t)
        print("    %-10s %10s %10s %10s" % ("band", "OFF", "ON_norm", "delta"))
        for lab, lo, hi in BANDS[6:]:
            a = band(f, exo, lo, hi)
            b = band(f, exn * gain, lo, hi)
            print("    %-10s %10.2f %10.2f %+10.2f"
                  % (lab, 10 * np.log10(a), 10 * np.log10(b),
                     10 * np.log10(b / a)))

    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except Exception:
        return
    if not common:
        return
    t = tg
    f, exo = idx[("off", t)]
    _, exn = idx[("on", t)]
    # notched bins hold no valid value; plotting them as 0 would render them
    # as -3000 dB and flatten everything else into a line
    valid = np.ones_like(f, dtype=bool)
    for a, b in NOTCH:
        valid &= ~((f > a) & (f < b))
    db_o = np.where(valid, 10 * np.log10(np.maximum(exo, 1e-300)), np.nan)
    db_n = np.where(valid, 10 * np.log10(np.maximum(exn * gain, 1e-300)), np.nan)
    ff = np.linspace(20e3, 96e3, 2400)
    pl_o = np.interp(ff, f, db_o)
    pl_n = np.interp(ff, f, db_n)
    good = np.isfinite(io_) & np.isfinite(pl_n)
    lo = min(np.nanmin(pl_o[good]), np.nanmin(pl_n[good])) - 4
    hi = max(np.nanmax(pl_o[good]), np.nanmax(pl_n[good])) + 4
    fig, ax = plt.subplots(2, 1, figsize=(11.5, 8.5), sharex=True)
    ax[0].plot(ff / 1e3, pl_o, lw=1.5, label="OFF, silence-baselined active noise")
    ax[0].plot(ff / 1e3, pl_n, lw=1.5, label="ON, rescaled onto the OFF tone level")
    for a, b in NOTCH:
        ax[0].axvspan(a / 1e3, b / 1e3, color="0.85", alpha=0.6, lw=0)
    ax[0].set_xlim(20, 96)
    ax[0].set_ylim(lo, hi)
    ax[0].set_ylabel("dB re 1 Hz/FS$^2$")
    ax[0].set_title("JM21 local playback, %s: All-To-DSD OFF vs ON\n"
                    "grey = notched (1 kHz and harmonics 1-5); "
                    "observable band 20-96 kHz" % t)
    ax[0].grid(alpha=0.3)
    ax[0].legend(fontsize=8, loc="upper right")
    ax[1].plot(ff / 1e3, pl_n - pl_o, lw=1.5, color="crimson",
               label="ON_norm - OFF  (excess power)")
    for a, b, c in ((20, 20000, "#dbeafe"), (20000, 44000, "#fee2e2"),
                    (44000, 96000, "#fef9c3")):
        ax[1].axvspan(a / 1e3, b / 1e3, color=c, alpha=0.25)
    for a, b in NOTCH:
        ax[1].axvspan(a / 1e3, b / 1e3, color="0.85", alpha=0.6, lw=0)
    ax[1].axhline(0, color="k", lw=0.7)
    ax[1].set_xlim(20, 96)
    d = (pl_n - pl_o)[good]
    ax[1].set_ylim(min(-5, float(np.nanmin(d)) - 3), max(5, float(np.nanmax(d)) + 3))
    ax[1].set_xlabel("frequency (kHz)")
    ax[1].set_ylabel("dB")
    ax[1].set_title("below 0 = All-To-DSD removed in-band power;   "
                    "above 0 = it added power")
    ax[1].grid(alpha=0.3)
    ax[1].legend(fontsize=8, loc="upper right")
    fig.tight_layout()
    p = os.path.join(TMP, "local_off_on.png")
    fig.savefig(p, dpi=130)
    print("\nwrote %s" % p)

    with open(os.path.join(TMP, "b2_analysis.json"), "w", encoding="utf-8") as fh:
        json.dump({("%s/%s" % k): {kk: vv for kk, vv in v.items()
                                   if not isinstance(vv, np.ndarray)}
                   for k, v in M.items()}, fh, indent=2, default=float)


if __name__ == "__main__":
    main()