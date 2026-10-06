# -*- coding: utf-8 -*-
"""Is the sideband comb present with All-To-DSD OFF?

If it is present in both, it is not produced by the DSD shaper and can be
removed from the DSP line of enquiry.  Same peak-picker settings on both sides
so the comparison is fair (settings that were unstable when varied are held
fixed here).
"""
import os
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
SR = 192000
GUARD = SR


def peaks(y, lo, hi, minsep=8.0, top=40):
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / SR)
    m = (fr >= lo) & (fr <= hi)
    idx = np.where(m)[0]
    cand = [i for i in idx[1:-1] if sp[i] >= sp[i - 1] and sp[i] > sp[i + 1]]
    cand.sort(key=lambda i: -sp[i])
    kept = []
    for i in cand:
        if any(abs(fr[i] - fr[j]) < minsep for j in kept):
            continue
        kept.append(i)
        if len(kept) >= top:
            break
    kept.sort()
    return np.array([fr[i] for i in kept]), np.array(
        [20 * np.log10(sp[i] + 1e-30) for i in kept])


def describe(tag, path, fc):
    if not os.path.exists(path):
        print("  %-34s MISSING" % tag)
        return
    y = np.load(path)[GUARD:].mean(axis=1)
    f, lv = peaks(y, fc - 300, fc + 300)
    if len(f) < 5:
        print("  %-34s only %d peaks in +-300 Hz" % (tag, len(f)))
        return
    d = np.diff(f)
    d = d[d > 1.0]
    med = float(np.median(d)) if len(d) >= 3 else float("nan")
    std = float(np.std(d)) if len(d) >= 3 else float("nan")
    print("  %-34s peaks=%-4d spacing median=%7.3f std=%6.3f  n_gaps=%d"
          % (tag, len(f), med, std, len(d)))
    print("       offsets: %s" % " ".join("%+.1f" % (v - fc) for v in f[:16]))
    print("       levels : %s" % " ".join("%.1f" % v for v in lv[:16]))


if __name__ == "__main__":
    print("=== 1 kHz -6 dBFS, same peak-picker settings on both sides ===\n")
    describe("All-To-DSD OFF", os.path.join(TMP, "off_1k_-6dBFS.npy"), 1000.0)
    describe("All-To-DSD ON ", os.path.join(TMP, "cap_1k.npy"), 1000.0)
    print("\n=== silence ===\n")
    describe("All-To-DSD OFF", os.path.join(TMP, "off_silence.npy"), 1000.0)
    describe("All-To-DSD ON ", os.path.join(TMP, "cap_silence.npy"), 1000.0)
    print("\ninterpretation:")
    print("  comb present in BOTH -> not produced by the DSD shaper")
    print("  comb only with ON    -> belongs to the All-To-DSD path")