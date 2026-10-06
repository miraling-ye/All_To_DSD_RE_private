# -*- coding: utf-8 -*-
"""Non-overload operating point confirmation round.

Question this round answers, and only this one:

    at input levels where a 1 kHz tone can be extracted reliably but the
    common PCM/analog path is not yet in overload, is the IN-BAND noise with
    All-To-DSD ON higher, equal, or lower than with it OFF?

Deliberately NOT attempted here: spectral shape fitting against the shaper
NTF.  Round 36 established that the analog excess above ~44 kHz is dominated
by the CS43198 and cannot discriminate 4-tap from 6-tap.

Subcommands
-----------
    gen             write the 24-bit 192 kHz source WAVs
    rec off         record every level with All-To-DSD OFF   (you toggle it)
    rec on          record every level with All-To-DSD ON    (you toggle it)
    report          coherent-detection metrics, validity grading,
                    linear-power excess PSD, level trend

Ladder: -10, -15, -20, -25, -30 dBFS, plus silence, 25 s each, both states.
-10 is added above the original -15..-30 ask because -6 dBFS is known to
overload the common path while -15 is predicted to sit 1.8 dB below the analog
floor; -10 is the only level predicted to keep the tone above the floor
(+3.2 dB) while still possibly being below overload.  Its clip% is the key
readout for where overload actually begins.

Calibration taken from the round-35 captures with this same detector:
chain attenuation 36.6 dB, active floor -52.80 dBFS RMS, estimator floor
-116.60 dBFS (63.8 dB processing gain), so every level is expected VALID.

Why coherent detection and not "strongest FFT bin"
--------------------------------------------------
Round 36 found that the strongest bin inside 900-1100 Hz wanders between
921 and 1022 Hz across files with only 11-15 dB SNR -- that is the extreme
value statistic of a noise spectrum, not a signal.  Here the tone frequency
is known exactly, so a matched filter (direct correlation against
cos/sin at exactly 1000 Hz) gives the amplitude and phase with no search at
all.  192000/1000 = 192 is an integer, so the tone is exactly periodic and
the correlation is coherent over the whole capture.
"""
import json
import os
import struct
import sys
import time

import numpy as np
from scipy.signal import welch

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
from jm21_analog import RATE, CH, read_wav_mono24  # noqa: E402

import sounddevice as sd  # noqa: E402


def _resolve(kind, must, hostapi_wasapi=True):
    """Find a device by name at run time.

    Hard-coded indices drift: the same Realtek line-in was idx 30 earlier in
    this project and is idx 28 now, because other audio endpoints appeared
    and disappeared.  Exclusive WASAPI open only works on the WASAPI host,
    so the host API is part of the match, not an optional preference.
    """
    apis = sd.query_hostapis()
    for i, d in enumerate(sd.query_devices()):
        if d["max_%s_channels" % kind] <= 0:
            continue
        name = d["name"]
        if not all(k in name for k in must):
            continue
        if hostapi_wasapi and "wasapi" not in apis[d["hostapi"]]["name"].lower():
            continue
        return i
    raise SystemExit("no %s device matching %s on WASAPI" % (kind, must))


# the JM21 analog output only exists while it is in USB DAC mode, so this is
# allowed to fail; the line-in is the one that must always resolve
try:
    OUT_IDX = _resolve("output", ("FiiO",))
except SystemExit:
    OUT_IDX = -1
IN_IDX = _resolve("input", ("\u7ebf\u8def\u8f93\u5165", "Realtek"))

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
SRC = os.path.join(TMP, "b1")
FS24 = 8388607.0
LEVELS = [-10.0, -15.0, -20.0, -25.0, -30.0]   # -10 fills the gap above -15
DURATION = 25.0                            # seconds, inside the 20-30 s ask
GUARD = 1.0
TONE = 1000.0
SRC_SECS = 30.0

# bands as requested; the 1 kHz tone is notched out of any band it touches
BANDS = [("20-250", 20, 250), ("250-1k", 250, 1000), ("1k-4k", 1000, 4000),
         ("4k-8k", 4000, 8000), ("8k-16k", 8000, 16000), ("16k-20k", 16000, 20000),
         ("30-44k", 30000, 44000), ("44-60k", 44000, 60000),
         ("60-80k", 60000, 80000), ("80-96k", 80000, 96000)]
INBAND = (20.0, 20000.0)
OOB = ("30-44k", "44-60k", "60-80k", "80-96k")   # above the audible band
TONE_GUARD = 25.0                          # +- Hz removed around 1 kHz

CLIP_HI = 0.98                             # float full scale
# Validity is graded on how far the tone sits above the MATCHED FILTER's own
# noise floor, not on how far it sits above the analog noise floor.  Coherent
# detection over N samples has ~N/2 processing gain (54 dB here), so a tone
# well below the device floor is still measured to a fraction of a dB -- and
# the tone is only used as a normalisation reference, for which precision
# matters, not prominence.  tone_snr_vs_analog is reported as information and
# is EXPECTED to be negative at these levels.
VALID_MARGIN, WEAK_MARGIN = 20.0, 10.0
MIN_SECS = 20.0


# ----------------------------------------------------------------- generate
def write_wav24(path, mono, sr, nch=2):
    a = np.asarray(mono, dtype=np.float64)
    if a.ndim == 1:
        a = np.column_stack([a, a])
    n = a.shape[0]
    v = np.clip(np.rint(a * FS24), -8388608, 8388607).astype(np.int64)
    data = bytearray()
    for i in range(n):
        for c in range(nch):
            data += struct.pack("<i", int(v[i, c]))[:3]
    with open(path, "wb") as f:
        f.write(b"RIFF")
        f.write(struct.pack("<I", 36 + len(data)))
        f.write(b"WAVEfmt ")
        f.write(struct.pack("<IHHIIHH", 16, 1, nch, sr, sr * nch * 3, nch * 3, 24))
        f.write(b"data")
        f.write(struct.pack("<I", len(data)))
        f.write(bytes(data))
    return float(np.max(np.abs(v[:, 0])) / FS24)


def cmd_gen():
    os.makedirs(SRC, exist_ok=True)
    n = int(round(RATE * SRC_SECS))
    t = np.arange(n) / RATE
    cases = [("silence", np.zeros(n))]
    for lv in LEVELS:
        cases.append(("1k_%ddBFS" % int(-lv),
                      10 ** (lv / 20.0) * np.sin(2 * np.pi * TONE * t)))
    for name, mono in cases:
        p = os.path.join(SRC, "%s_%d.wav" % (name, RATE))
        pk = write_wav24(p, mono, RATE)
        got = 20 * np.log10(pk) if pk > 0 else float("-inf")
        cyc = RATE / TONE
        print("%-30s %6.1f s  peak %.8f  (%+7.3f dBFS, target %+.1f)"
              % (os.path.basename(p), SRC_SECS, pk, got, -999 if pk == 0 else got))
    print("\n%d samples per tone cycle at %d Hz -> exactly %d, so every file is"
          % (cyc, RATE, cyc))
    print("phase-coherent and the matched filter is exact over the whole capture.")


# ------------------------------------------------------------------ capture
def capture(wav, out_path, seconds=DURATION):
    x, sr = read_wav_mono24(wav)
    need = int(RATE * seconds)
    sig = np.tile(x, int(np.ceil(need / len(x))))[:need]
    st = np.column_stack([sig, sig]).astype(np.float32)
    ws = sd.WasapiSettings(exclusive=True, auto_convert=False)
    rec = sd.InputStream(device=IN_IDX, samplerate=RATE, channels=CH,
                         dtype="float32", extra_settings=ws)
    with rec:
        play = sd.OutputStream(device=OUT_IDX, samplerate=sr, channels=CH,
                               dtype="float32", extra_settings=ws)
        with play:
            chunks, pos, t0 = [], 0, time.time()
            while pos < need:
                n = min(32768, need - pos)
                play.write(st[pos:pos + n])
                b, of = rec.read(n)
                if of:
                    play.abort()
                    rec.abort()
                    raise RuntimeError("record overrun")
                chunks.append(b.copy())
                pos += n
    arr = np.concatenate(chunks, axis=0)
    np.save(out_path, arr)
    return arr, time.time() - t0


def cmd_rec(state):
    if state not in ("off", "on"):
        raise SystemExit("rec needs 'off' or 'on'")
    print("\n" + "=" * 78)
    print("  All-To-DSD must be %s for this run." % state.upper())
    print("  Confirm on the device now, then press Enter.")
    print("=" * 78)
    input()
    os.makedirs(SRC, exist_ok=True)
    jobs = [("silence", os.path.join(SRC, "silence_%d.wav" % RATE))]
    for lv in LEVELS:
        jobs.append(("%+ddBFS" % lv,
                     os.path.join(SRC, "1k_%ddBFS_%d.wav" % (int(-lv), RATE))))
    for tag, wav in jobs:
        if not os.path.exists(wav):
            print("  MISSING %s -- run 'gen' first" % wav)
            continue
        out = os.path.join(TMP, "b1_%s_%s.npy" % (tag.replace("+", "m").replace("-", "m"), state))
        if os.path.exists(out):
            print("  reuse %s" % os.path.basename(out))
            continue
        print("  recording %-10s %s ..." % (tag, state), end="", flush=True)
        arr, wall = capture(wav, out)
        pk = float(np.max(np.abs(arr)))
        print(" done  %.1f s wall, peak %.2f dBFS -> %s"
              % (wall, 20 * np.log10(pk + 1e-30), os.path.basename(out)))


# ----------------------------------------------------------------- analysis
def psd(x):
    return welch(x, fs=RATE, window="hann", nperseg=262144, noverlap=131072,
                 detrend="constant", scaling="density", return_onesided=True)


def band_power(f, p, lo, hi):
    m = (f >= lo) & (f < min(hi, RATE / 2))
    if (m & (f > TONE - TONE_GUARD) & (f < TONE + TONE_GUARD)).any():
        m &= ~((f > TONE - TONE_GUARD) & (f < TONE + TONE_GUARD))
    return float(p[m].sum()) if m.any() else float("nan")


def metrics(path):
    a = np.load(path).astype(np.float64)
    secs_total = len(a) / RATE
    g = int(GUARD * RATE)
    a = a[g:]
    secs = len(a) / RATE
    peak = float(np.max(np.abs(a)))
    clip_rate = float(np.mean(np.abs(a) >= CLIP_HI))
    y = a.mean(axis=1)
    n = len(y)
    # matched filter at exactly 1 kHz: no search, exact amplitude and phase
    k = np.arange(n)
    ph = 2 * np.pi * TONE * k / RATE
    yc = y - y.mean()
    ca = 2.0 * np.dot(yc, np.cos(ph)) / n
    sa = 2.0 * np.dot(yc, np.sin(ph)) / n
    amp = float(np.hypot(ca, sa))
    phase = float(np.degrees(np.arctan2(-sa, ca)))
    resid = yc - (ca * np.cos(ph) + sa * np.sin(ph))
    fr, pr = psd(resid)
    # noise around the tone from the sidebands only, so the tone cannot leak in
    sb = ((fr > TONE - 60) & (fr < TONE - TONE_GUARD)) | \
         ((fr > TONE + TONE_GUARD) & (fr < TONE + 60))
    noise_pow = float(pr[sb].mean() * 120.0)     # two 60 Hz-wide sidebands
    snr_analog = 10 * np.log10((amp ** 2 / 2.0) / max(noise_pow, 1e-300))
    # noise floor of the matched-filter estimator itself: a complex amplitude
    # estimated from N samples of noise of rms sigma has expected magnitude
    # sigma*sqrt(2/N).  This is the quantity that decides whether the tone
    # amplitude is usable as a reference.
    sig_rms = float(np.sqrt(np.mean(yc ** 2)))
    det_noise = sig_rms * np.sqrt(2.0 / n)
    margin = 20 * np.log10(amp / max(det_noise, 1e-300))
    f, p = psd(y)
    tone_pow = float(amp ** 2 / 2.0)
    return dict(path=os.path.basename(path), secs=secs, secs_total=secs_total,
                peak_db=20 * np.log10(peak + 1e-30), clip_rate=clip_rate,
                tone_amp=amp, tone_db=20 * np.log10(amp + 1e-30), tone_phase=phase,
                tone_snr=snr_analog, tone_margin=margin, det_noise_amp=det_noise,
                tone_pow=tone_pow,
                inband_pow=band_power(f, p, *INBAND),
                bands={lab: band_power(f, p, lo, hi) for lab, lo, hi in BANDS},
                rms_db=20 * np.log10(float(np.sqrt(np.mean(y ** 2))) + 1e-30),
                f=f, p=p)


def grade(m):
    reasons = []
    if m["clip_rate"] > 0:
        reasons.append("clipping %.3f%%" % (m["clip_rate"] * 100))
    if m["secs"] < MIN_SECS:
        reasons.append("only %.1f s" % m["secs"])
    if m["tone_margin"] < WEAK_MARGIN:
        reasons.append("tone only %.1f dB above the estimator floor" % m["tone_margin"])
    if reasons:
        g = "INVALID"
    elif m["tone_margin"] < VALID_MARGIN:
        g = "WEAK"
        reasons.append("estimator margin %.1f dB < %.0f" % (m["tone_margin"], VALID_MARGIN))
    else:
        g = "VALID"
    return g, reasons


def load(state, tag):
    p = os.path.join(TMP, "b1_%s_%s.npy" % (tag, state))
    return metrics(p) if os.path.exists(p) else None


def cmd_report():
    tags = ["silence"] + ["m%ddBFS" % int(-lv) for lv in LEVELS]
    res = {}
    for st in ("off", "on"):
        res[st] = {}
        for tg in tags:
            m = load(st, tg)
            if m:
                res[st][tg] = m
    if "off" not in res or "on" not in res:
        print("need both an 'off' and an 'on' run; have off=%d on=%d files"
              % (len(res.get("off", {})), len(res.get("on", {}))))
        return

    print("=" * 100)
    print("per-file metrics (coherent detection at exactly 1 kHz, no search)")
    print("=" * 100)
    print("%-12s %-4s %8s %8s %9s %9s %8s %8s %8s %7s  %s"
          % ("level", "st", "secs", "peak dB", "tone dB", "phase deg",
             "margin", "vs analog", "in-band", "clip%", "grade"))
    order = []
    for tg in tags:
        for st in ("off", "on"):
            m = res[st].get(tg)
            if not m:
                continue
            g, why = grade(m)
            order.append((tg, st, m, g, why))
            print("%-12s %-4s %8.1f %8.2f %9.2f %9.2f %8.1f %8.1f %8.2f %7.3f  %s%s"
                  % (tg, st, m["secs"], m["peak_db"], m["tone_db"],
                     m["tone_phase"], m["tone_margin"], m["tone_snr"],
                     10 * np.log10(m["inband_pow"]), m["clip_rate"] * 100,
                     g, ("  <- " + "; ".join(why)) if why else ""))
    print("\n  margin  = tone amplitude above the matched-filter estimator's own noise")
    print("            floor; this is what makes the tone usable as a reference.")
    print("  vs analog= tone versus the device's local analog noise; expected to be")
    print("            negative at these levels and that is fine.")

    print("\nrepeatability of the tone reference between the OFF and ON runs:")
    for lv in LEVELS:
        tg = "m%ddBFS" % int(-lv)
        mo, mn = res["off"].get(tg), res["on"].get(tg)
        if mo and mn:
            print("  %+6d dBFS : OFF %8.3f dBFS   ON %8.3f dBFS   diff %+6.3f dB"
                  % (lv, mo["tone_db"], mn["tone_db"], mn["tone_db"] - mo["tone_db"]))

    print("\n" + "=" * 100)
    print("ON vs OFF, linear power, ON rescaled by gain = tone_on / tone_off")
    print("=" * 100)
    print("%-12s %-8s %10s %10s %10s %10s %9s"
          % ("level", "grade", "tone gain", "in-band", "excess", "20-96k", "verdict"))
    trend = []
    for lv in LEVELS:
        tg = "m%ddBFS" % int(-lv)
        mo, mn = res["off"].get(tg), res["on"].get(tg)
        if not mo or not mn:
            continue
        go, _ = grade(mo)
        gn, _ = grade(mn)
        g = "INVALID" if "INVALID" in (go, gn) else ("WEAK" if "WEAK" in (go, gn) else "VALID")
        gain = mn["tone_pow"] / mo["tone_pow"] if mo["tone_pow"] > 0 else float("nan")
        scale = 1.0 / gain if np.isfinite(gain) and gain > 0 else float("nan")
        ib_off = mo["inband_pow"]
        ib_on = mn["inband_pow"] * scale
        d_ib = 10 * np.log10(ib_on / ib_off) if ib_off > 0 else float("nan")
        oob_off = sum(mo["bands"][l] for l in OOB)
        oob_on = sum(mn["bands"][l] for l in OOB) * scale
        d_oob = 10 * np.log10(oob_on / oob_off) if oob_off > 0 else float("nan")
        trend.append((lv, g, gain, d_ib, d_oob))
        print("%-12s %-8s %10.2f %10.2f %10.2f %10.2f %9s"
              % ("%+d dBFS" % lv, g, 10 * np.log10(gain) if gain > 0 else float("nan"),
                 10 * np.log10(ib_off), 10 * np.log10(ib_on), d_oob,
                 "no in-band change" if abs(d_ib) < 0.5 else
                 ("worse" if d_ib > 0 else "better")))

    print("\n" + "=" * 100)
    print("level trend (valid points only)")
    print("=" * 100)
    vs = [(lv, g, d_ib, d_oob) for lv, g, _, d_ib, d_oob in trend if g == "VALID"]
    if not vs:
        print("  no VALID level; cannot draw a trend. WEAK points:")
        for lv, g, gi, d_ib, d_oob in trend:
            print("    %+d dBFS  %-8s in-band %+0.2f dB  out-band %+0.2f dB"
                  % (lv, g, d_ib, d_oob))
        return
    print("  %-10s %-8s %10s %10s" % ("level", "grade", "in-band d", "out-band d"))
    for lv, g, d_ib, d_oob in vs:
        print("  %-10s %-8s %+10.2f %+10.2f" % ("%+d dBFS" % lv, g, d_ib, d_oob))
    ds = [abs(t[2]) for t in vs]
    spread = max(ds) - min(ds)
    print("\n  in-band delta spread across valid levels: %.2f dB" % spread)
    if spread < 1.0 and abs(np.mean([t[2] for t in vs])) < 1.0:
        print("  -> level-INDEPENDENT, and near zero:")
        print("     the earlier +2..+6 dB most likely came from statistics or the")
        print("     common path, not a stable All-To-DSD in-band cost.")
    elif spread < 1.5:
        print("  -> level-INDEPENDENT excess: supports an ON floor / downstream noise")
        print("     difference that does not scale with the input.")
    else:
        print("  -> level-DEPENDENT: looks like a fixed noise plus a signal-related")
        print("     term, with the low end swallowed by the floor.")


if __name__ == "__main__":
    a = sys.argv[1:] or ["report"]
    if a[0] == "gen":
        cmd_gen()
    elif a[0] == "rec":
        cmd_rec(a[1] if len(a) > 1 else "off")
    elif a[0] == "report":
        cmd_report()
    else:
        raise SystemExit(__doc__)