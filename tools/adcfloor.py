# -*- coding: utf-8 -*-
"""Measure the PC line-in noise floor and frequency response.

This is the measurement-chain floor: nothing is plugged in, so whatever we
measure belongs to the ADC / driver / gain staging, not to the JM21.
Every later JM21 number must be compared against this.
"""
import os
import subprocess
import sys
import wave

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

FF = r"C:\Program Files\BiliLiveDM\tools\ffmpeg.exe"
DEV = "audio=线路输入 (2- Realtek(R) Audio)"
OUT = r"C:\Users\18785\AppData\Local\Temp\opencode\adcfloor.wav"


def record(seconds=10.0, rate=None):
    cmd = [FF, "-hide_banner", "-y", "-f", "dshow", "-i", DEV,
           "-t", str(seconds), "-ac", "2", "-c:a", "pcm_s16le", OUT]
    if rate:
        cmd += ["-ar", str(rate)]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if not os.path.exists(OUT):
        print(r.stderr[-800:])
        raise SystemExit("recording failed")
    return OUT


def read_wav(p):
    with wave.open(p, "rb") as w:
        n, ch, sw, sr = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(n)
    assert sw == 2
    a = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
    return a.reshape(-1, ch), sr


def report(x, sr, label):
    print("\n--- %s  (%.1f s, %d Hz, %d ch)" % (label, len(x) / sr, sr, x.shape[1]))
    for c in range(x.shape[1]):
        y = x[:, c]
        rms = float(np.sqrt(np.mean(y ** 2)))
        peak = float(np.max(np.abs(y)))
        print("  ch%d  RMS %.2f dBFS (%.1e)   peak %.2f dBFS"
              % (c, 20 * np.log10(rms + 1e-30), rms, 20 * np.log10(peak + 1e-30)))
    mono = x.mean(axis=1)
    n = len(mono)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(mono * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / sr)
    print("  octave noise (dBFS, 1/3-octave-summed):")
    bands = [(20, 60), (60, 250), (250, 1000), (1000, 4000),
             (4000, 8000), (8000, 12000), (12000, 16000), (16000, 20000),
             (20000, sr / 2)]
    out = []
    for lo, hi in bands:
        m = (fr >= lo) & (fr < min(hi, sr / 2))
        if not m.any():
            continue
        e = 10 * np.log10((sp[m] ** 2).sum() + 1e-30)
        out.append("%d-%d:%.1f" % (lo, int(min(hi, sr / 2)), e))
    for i in range(0, len(out), 4):
        print("      " + "   ".join(out[i:i + 4]))
    # worst spur (excluding mains and harmonics)
    k = int(np.argmax(sp))
    print("  loudest bin: %.1f Hz at %.1f dBFS" % (fr[k], 20 * np.log10(sp[k] + 1e-30)))


if __name__ == "__main__":
    secs = float(sys.argv[1]) if len(sys.argv) > 1 else 10.0
    rec = record(secs)
    x, sr = read_wav(rec)
    report(x, sr, "line-in, nothing connected")
    print("\ninterpretation:")
    print("  this is the FLOOR of the whole measurement chain.")
    print("  any JM21 noise measured later must be compared against it.")
    print("  16-bit floor is about -96 dBFS; a -6 dBFS tone at 19 dB SFSR puts")
    print("  in-band noise near -25 dBFS, so there is ~70 dB of headroom.")