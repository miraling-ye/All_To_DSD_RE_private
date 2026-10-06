# -*- coding: utf-8 -*-
"""OFF vs ON at -60 dBFS: the clean, non-overloaded paired comparison.

-60 dBFS sits ~26 dB above the ADC floor and ~54 dB below the overload knee
seen at -6 dBFS, so this is where the shaper's in-band effect should be visible
without either confound.

Also sweeps -40 / -60 dBFS within each state to expose the input-level
dependence, which is what separates "the shaper works" from "the device is
overloading".
"""
import os
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
SR = 192000
GUARD = 1.0
BANDS = [(20, 250), (250, 1000), (1000, 4000), (4000, 8000), (8000, 16000),
         (16000, 20000), (20000, 30000), (30000, 44000), (44000, 60000),
         (60000, 80000), (80000, 96000)]
FLOOR = {(20, 250): -72.5, (250, 1000): -69.6, (1000, 4000): -70.5,
         (4000, 8000): -74.4, (8000, 16000): -82.8, (16000, 20000): -84.3,
         (20000, 30000): -74.9, (30000, 44000): -79.0, (44000, 60000): -78.8,
         (60000, 80000): -76.7, (80000, 96000): -81.3}


def meas(path):
    y = np.load(path)[int(GUARD * SR):].mean(axis=1)
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / SR)
    out = {}
    for k in BANDS:
        m = (fr >= k[0]) & (fr < min(k[1], SR / 2))
        out[k] = 10 * np.log10((sp[m] ** 2).sum() + 1e-30) if m.any() \
            else float("nan")
    near = np.abs(fr - 1000.0) < 25
    fund = float(sp[near].max()) if near.any() else float("nan")
    ib = (fr >= 20) & (fr <= 20000)
    resid = float(np.sqrt((sp[ib & ~near] ** 2).sum()))
    return dict(fund=20 * np.log10(fund + 1e-30),
                resid=20 * np.log10(resid + 1e-30),
                sfsr=20 * np.log10(fund / max(resid, 1e-30)), b=out)


def head(t, m):
    print("  %-24s fund %7.2f  in-band %7.2f  SFSR %6.1f"
          % (t, m["fund"], m["resid"], m["sfsr"]))


if __name__ == "__main__":
    print("=== paired OFF vs ON at 1 kHz -60 dBFS ===\n")
    po = os.path.join(TMP, "off_1k_-60dBFS.npy")
    pn = os.path.join(TMP, "on_1k_-60dBFS.npy")
    if not (os.path.exists(po) and os.path.exists(pn)):
        print("missing a capture")
    else:
        mo, mn = meas(po), meas(pn)
        head("OFF", mo)
        head("ON", mn)
        print("\n  %-12s %9s %9s %9s %9s" % ("band", "OFF", "ON", "delta", "floor"))
        for k in BANDS:
            a, b = mo["b"][k], mn["b"][k]
            lab = "%d-%dk" % (k[0] // 1000, min(k[1], 96000) // 1000)
            print("  %-12s %9.2f %9.2f %+9.2f %9.1f"
                  % (lab, a, b, b - a, FLOOR[k]))

    print("\n=== input-level dependence within each state (in-band 250-4k) ===")
    print("  %-10s %12s %12s" % ("input", "OFF", "ON"))
    rows = [("silence", "off_silence.npy", "cap_silence.npy"),
            ("-60 dBFS", "off_1k_-60dBFS.npy", "on_1k_-60dBFS.npy"),
            ("-40 dBFS", None, "on_1k_-40dBFS.npy"),
            ("-6 dBFS", "off_1k_-6dBFS.npy", "cap_1k.npy")]
    for name, fo, fn in rows:
        cells = []
        for f in (fo, fn):
            if f and os.path.exists(os.path.join(TMP, f)):
                m = meas(os.path.join(TMP, f))
                tot = 10 * np.log10(10 ** (m["b"][(250, 1000)] / 10)
                                    + 10 ** (m["b"][(1000, 4000)] / 10))
                cells.append("%8.2f dBFS" % tot)
            else:
                cells.append("%13s" % "-")
        print("  %-10s %s" % (name, "  ".join(cells)))
    print("\n  interpretation:")
    print("   ON in-band BELOW OFF at -60/-40  -> the shaper does reduce in-band")
    print("                                      noise; -6 dBFS was simply overloaded")
    print("   ON in-band equal or ABOVE OFF    -> no in-band benefit; points to H2/H3")