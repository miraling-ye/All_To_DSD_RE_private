# -*- coding: utf-8 -*-
"""Line-in noise floor at the NATIVE format: 192 kHz, WASAPI exclusive.

Nothing plugged in -> this is the floor of the entire measurement chain.
Every later JM21 number must be read against it.

Exclusive + InputStream is required: shared mode and the dshow/ffmpeg path both
report 44100 Hz / 16-bit regardless of the Advanced-tab setting.
"""
import sys
import time

import numpy as np
import sounddevice as sd

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

IDX = 30          # 线路输入 (2- Realtek(R) Audio), Windows WASAPI
RATE = 192000
CH = 2
SECONDS = 15.0


def capture():
    st = sd.InputStream(device=IDX, samplerate=RATE, channels=CH,
                        dtype="float32",
                        extra_settings=sd.WasapiSettings(exclusive=True,
                                                        auto_convert=False))
    with st:
        print("  WASAPI exclusive, rate=%d ch=%d dtype=%s"
              % (st.samplerate, st.channels, st.dtype))
        n_want = int(RATE * SECONDS)
        got = 0
        chunks = []
        t0 = time.time()
        while got < n_want:
            b, of = st.read(min(65536, n_want - got))
            if of:
                st.abort()
                raise SystemExit("overrun -- lower the gain or use a shorter take")
            chunks.append(b.copy())
            got += len(b)
        print("  captured %d frames (%.2f s) in %.1f s wall"
              % (got, got / RATE, time.time() - t0))
    return np.concatenate(chunks, axis=0)


def report(x, sr):
    print("\n=== line-in noise floor, %d Hz, nothing connected ===" % sr)
    print("  %d frames, %.2f s, %d ch" % (len(x), len(x) / sr, x.shape[1]))
    for c in range(x.shape[1]):
        y = x[:, c]
        rms = float(np.sqrt(np.mean(y ** 2)))
        print("  ch%d  RMS %7.2f dBFS (%.3e)   peak %7.2f dBFS   DC %+.2e"
              % (c, 20 * np.log10(rms + 1e-30), rms,
                 20 * np.log10(float(np.max(np.abs(y))) + 1e-30),
                 float(np.mean(y))))
    y = x.mean(axis=1)
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / sr)

    print("  integrated band noise (dBFS):")
    bands = [(20, 60), (60, 250), (250, 1000), (1000, 4000), (4000, 8000),
             (8000, 12000), (12000, 16000), (16000, 20000), (20000, 30000),
             (30000, 44000), (44000, 60000), (60000, 80000), (80000, sr / 2)]
    cells = []
    for lo, hi in bands:
        hi = min(hi, sr / 2)
        m = (fr >= lo) & (fr < hi)
        if not m.any():
            continue
        cells.append("%d-%dk:%.1f" % (lo, int(hi / 1000),
                                      10 * np.log10((sp[m] ** 2).sum() + 1e-30)))
    for i in range(0, len(cells), 4):
        print("      " + "   ".join(cells[i:i + 4]))

    m = fr > 20
    k = int(np.argmax(np.where(m, sp, 0.0)))
    print("  loudest bin >20 Hz: %.1f Hz at %.1f dBFS"
          % (fr[k], 20 * np.log10(sp[k] + 1e-30)))
    hi_band = (fr >= 20000)
    print("  energy above 20 kHz: %.1f dBFS"
          % (10 * np.log10((sp[hi_band] ** 2).sum() + 1e-30)))
    print("\n  NOTE: 24-bit device, but PortAudio delivers float32; treat the")
    print("  24-bit range as the limit and this measured floor as the real one.")


if __name__ == "__main__":
    x = capture()
    report(x, RATE)
    print("\nthis is the measurement-chain floor; compare all JM21 numbers to it.")
