# -*- coding: utf-8 -*-
"""All-To-DSD OFF vs ON, same chain, same signals.

ON captures already on disk (recorded while All-To-DSD was ON):
    cap_silence.npy   silence
    cap_1k.npy        1 kHz -6 dBFS
OFF captures are taken now, one file per input, then compared.

Everything is derived from the array length and the known record rate; the
first second is discarded on both sides so the comparison is like for like.
"""
import os
import sys

import numpy as np
import sounddevice as sd

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
from jm21_analog import OUT_IDX, IN_IDX, RATE, read_wav_mono24  # noqa: E402

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
A1 = os.path.join(TMP, "a1")
GUARD = 1.0
BANDS = [(20, 250), (250, 1000), (1000, 4000), (4000, 8000),
         (8000, 16000), (16000, 20000), (20000, 30000), (30000, 44000),
         (44000, 60000), (60000, 80000), (80000, 96000)]


def record(wav, tag, seconds=12.0):
    out = os.path.join(TMP, "off_%s.npy" % tag)
    if os.path.exists(out):
        print("   reusing %s" % os.path.basename(out), flush=True)
        return out
    x, sr = read_wav_mono24(wav)
    need = int(RATE * seconds)
    sig = np.tile(x, int(np.ceil(need / len(x))))[:need]
    st = np.column_stack([sig, sig]).astype(np.float32)
    ws = sd.WasapiSettings(exclusive=True, auto_convert=False)
    rec = sd.InputStream(device=IN_IDX, samplerate=RATE, channels=2,
                         dtype="float32", extra_settings=ws)
    with rec:
        play = sd.OutputStream(device=OUT_IDX, samplerate=sr, channels=2,
                               dtype="float32", extra_settings=ws)
        with play:
            chunks, pos = [], 0
            while pos < need:
                n = min(32768, need - pos)
                play.write(st[pos:pos + n])
                b, of = rec.read(n)
                if of:
                    raise SystemExit("overrun")
                chunks.append(b.copy())
                pos += n
    np.save(out, np.concatenate(chunks, axis=0))
    print("   recorded %s (All-To-DSD OFF)" % os.path.basename(out), flush=True)
    return out


def bands(x, sr, tone=1000.0):
    y = x[int(GUARD * sr):].mean(axis=1)
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / sr)
    out = {}
    for lo, hi in BANDS:
        m = (fr >= lo) & (fr < min(hi, sr / 2))
        out[(lo, hi)] = (10 * np.log10((sp[m] ** 2).sum() + 1e-30)
                         if m.any() else float("nan"))
    rms = float(np.sqrt(np.mean(y ** 2)))
    near = np.abs(fr - tone) < 25
    fund = float(sp[near].max()) if near.any() else float("nan")
    inband = (fr >= 20) & (fr <= 20000)
    resid = float(np.sqrt((sp[inband & ~near] ** 2).sum()))
    return dict(rms=20 * np.log10(rms + 1e-30), fund=20 * np.log10(fund + 1e-30),
                resid=20 * np.log10(resid + 1e-30), bands=out,
                sfsr=20 * np.log10(fund / max(resid, 1e-30)))


def show(label, m):
    print("  %-26s RMS %7.2f  fund %7.2f  in-band %7.2f  SFSR %6.1f"
          % (label, m["rms"], m["fund"], m["resid"], m["sfsr"]))


if __name__ == "__main__":
    print("recording OFF now ...", flush=True)
    off_sil = record(os.path.join(A1, "silence_192000.wav"), "silence")
    off_1k = record(os.path.join(A1, "1k_-6dBFS_192000.wav"), "1k_-6dBFS")
    off_60 = record(os.path.join(A1, "1k_-60dBFS_192000.wav"), "1k_-60dBFS")

    pairs = [
        ("silence", off_sil, os.path.join(TMP, "cap_silence.npy")),
        ("1 kHz -6 dBFS", off_1k, os.path.join(TMP, "cap_1k.npy")),
    ]
    for name, po, pn in pairs:
        print("\n" + "=" * 78)
        print("=== %s :All-To-DSD OFF vs ON ===" % name, flush=True)
        if not os.path.exists(pn):
            print("   no ON capture for this input")
            continue
        mo = bands(np.load(po), RATE)
        mn = bands(np.load(pn), RATE)
        show("OFF", mo)
        show("ON", mn)
        print("   %-14s %10s %10s %9s" % ("band", "OFF dBFS", "ON dBFS", "delta"))
        for k in BANDS:
            a, b = mo["bands"][k], mn["bands"][k]
            lab = "%d-%dk" % (k[0] // 1000, min(k[1], 96000) // 1000)
            if np.isfinite(a) and np.isfinite(b):
                print("   %-14s %10.2f %10.2f %+9.2f" % (lab, a, b, b - a))
    print("\ninterpretation:")
    print("  ON with lower in-band and clearly higher 20k+ energy -> noise shaping")
    print("  both similar -> the earlier observations were not from All-To-DSD")