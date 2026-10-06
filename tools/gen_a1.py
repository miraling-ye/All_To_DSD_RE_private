# -*- coding: utf-8 -*-
"""Generate the A1 test signals: exact, known PCM, no extra DSP anywhere.

  silence.wav        24-bit, all zeros
  1k_-60dBFS.wav     24-bit, 1 kHz sine at -60 dBFS
  1k_-6dBFS.wav      24-bit, 1 kHz sine at  -6 dBFS

Also emits the same set at 96 kHz and 192 kHz so the USB DAC can be fed at
every rate we intend to probe.  Amplitude is set from the 24-bit full-scale
integer range, and the realised peak is verified and reported.
"""
import os
import struct
import sys

import numpy as np

OUT = r"C:\Users\18785\AppData\Local\Temp\opencode\a1"
FS24 = 8388607.0            # +full scale of signed 24-bit


def write_wav(path, x, sr, nch=2):
    """x: float array in +-1 (per channel), interleaved. Writes signed 24-bit."""
    a = np.asarray(x, dtype=np.float64)
    if a.ndim == 1:
        a = np.column_stack([a, a])
    n = a.shape[0]
    v = np.clip(np.rint(a * FS24), -8388608, 8388607).astype(np.int64)
    left = v[:, :nch].astype("<i8")
    data = bytearray()
    for i in range(n):
        for c in range(nch):
            data += struct.pack("<i", int(left[i, c]))[:3]
    with open(path, "wb") as f:
        f.write(b"RIFF")
        f.write(struct.pack("<I", 36 + len(data)))
        f.write(b"WAVEfmt ")
        f.write(struct.pack("<IHHIIHH", 16, 1, nch, sr, sr * nch * 3, nch * 3, 24))
        f.write(b"data")
        f.write(struct.pack("<I", len(data)))
        f.write(bytes(data))
    peak = np.max(np.abs(left)) / FS24
    return peak


def main():
    os.makedirs(OUT, exist_ok=True)
    secs = 10.0
    for sr in (44100, 48000, 96000, 192000):
        n = int(round(sr * secs))
        t = np.arange(n) / sr
        cases = [
            ("silence", np.zeros(n)),
            ("1k_-60dBFS", 10 ** (-60.0 / 20.0) * np.sin(2 * np.pi * 1000.0 * t)),
            ("1k_-6dBFS", 10 ** (-6.0 / 20.0) * np.sin(2 * np.pi * 1000.0 * t)),
        ]
        for name, mono in cases:
            p = os.path.join(OUT, "%s_%d.wav" % (name, sr))
            pk = write_wav(p, mono, sr)
            print("%-34s %8d Hz  %7.2f s  realised peak %.6f (%+0.2f dBFS)"
                  % (os.path.basename(p), sr, secs, pk,
                     20 * np.log10(pk + 1e-30) if pk > 0 else -999.0))
        print()


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    main()