# -*- coding: utf-8 -*-
"""Measure the line-in noise floor at its NATIVE format via WASAPI.

Why WASAPI: MME / DirectSound expose the shared-mode mix format (44100 Hz here),
while the WASAPI endpoint (index 30) reports the real default format, 192000 Hz.
Going through dshow/ffmpeg silently resampled and truncated to 16 bit.

Run with nothing plugged in: whatever we measure is the floor of the whole
measurement chain, and every later JM21 number is compared against it.
"""
import sys
import time

import numpy as np
import sounddevice as sd

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

DEV = 30          # 线路输入 (2- Realtek(R) Audio) on Windows WASAPI
RATE = 192000
CH = 2
SECONDS = 15.0


def pick():
    devs = sd.query_devices()
    for d in devs:
        if int(d.get("max_input_channels", 0) or 0) > 0 and \
                d.get("hostapi") == 2 and "线路输入" in str(d.get("name", "")):
            return d["index"]
    raise SystemExit("WASAPI line-in not found")


def grab(exclusive):
    idx = pick()
    kwargs = dict(device=idx, samplerate=RATE, channels=CH, dtype="float32",
                  blocksize=0, latency="low")
    if exclusive:
        try:
            st = sd.Stream(**kwargs, extra_settings=sd.WasapiSettings(
                exclusive=True, auto_convert=False))
        except Exception as e:
            print("  exclusive open failed: %s" % e)
            return None, None
    else:
        st = sd.Stream(**kwargs)
    with st:
        actual = st.samplerate, st.channels, st.dtype, st.device
        print("  opened %s | rate=%s ch=%s dtype=%s" %
              ("EXCLUSIVE" if exclusive else "shared", actual[0], actual[1],
               actual[2]))
        t0 = time.time()
        chunks, n_want = [], int(RATE * SECONDS)
        got = 0
        while got < n_want:
            b, of = st.read(n_want - got)
            if of:
                st.abort()
                return None, None
            chunks.append(b.copy())
            got += len(b)
        print("  captured %.2f s in %.1f s wall" % (len(chunks) * 0, time.time() - t0)
              if False else "  captured %d frames (%.2f s)"
              % (sum(len(c) for c in chunks),
                 sum(len(c) for c in chunks) / actual[0]))
    return np.concatenate(chunks, axis=0), actual


def report(x, sr, tag):
    print("\n=== %s ===" % tag)
    print("  %d frames, %.2f s, %d Hz, %d ch" % (len(x), len(x) / sr, sr, x.shape[1]))
    for c in range(x.shape[1]):
        y = x[:, c]
        rms = float(np.sqrt(np.mean(y ** 2)))
        print("  ch%d RMS %7.2f dBFS (%.3e)   peak %7.2f dBFS   DC %+.2e"
              % (c, 20 * np.log10(rms + 1e-30), rms,
                 20 * np.log10(float(np.max(np.abs(y))) + 1e-30),
                 float(np.mean(y))))
    y = x.mean(axis=1)
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / sr)
    print("  band noise (dBFS, integrated):")
    bands = [(20, 60), (60, 250), (250, 1000), (1000, 4000), (4000, 8000),
             (8000, 12000), (12000, 16000), (16000, 20000), (20000, 30000),
             (30000, 44000), (44000, 60000), (60000, 80000), (80000, sr / 2)]
    cells = []
    for lo, hi in bands:
        hi = min(hi, sr / 2)
        m = (fr >= lo) & (fr < hi)
        if not m.any():
            continue
        e = 10 * np.log10((sp[m] ** 2).sum() + 1e-30)
        cells.append("%d-%dk:%.1f" % (lo, int(hi / 1000), e))
    for i in range(0, len(cells), 4):
        print("      " + "   ".join(cells[i:i + 4]))
    m = fr > 20
    k = int(np.argmax(np.where(m, sp, 0.0)))
    print("  loudest bin >20 Hz: %.1f Hz at %.1f dBFS" % (fr[k], 20 * np.log10(sp[k] + 1e-30)))
    return float(np.sqrt(np.mean(y ** 2)))


if __name__ == "__main__":
    print("WASAPI line-in device index:", pick())
    for excl in (True, False):
        print("\n--- trying %s mode" % ("EXCLUSIVE" if excl else "shared"))
        x, actual = grab(excl)
        if x is None:
            continue
        report(x, actual[0], "line-in noise floor, %s mode, %d Hz"
               % ("exclusive" if excl else "shared", actual[0]))
        break
    print("\nnothing was plugged in: this is the measurement-chain floor.")
    print("compare every later JM21 number against it.")