"""6-tap corrected model, measured properly: box-filter + decimate to 44.1 kHz
(what a DSD DAC's first stage does), then tone vs in-band noise."""
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import final_interp
from quant6 import A, B, fma

FS = 2822400.0
SYSR = 176400.0
TONE = 1000.0


def quantize(buf, d8=12.0, leak=1.0, guard=1e7, cap=None):
    n = 6
    s = [0.0] * n
    bits = []
    m = len(buf) if cap is None else min(cap, len(buf))
    for i in range(m):
        v = s[0] * A[0]
        for k in range(1, n):
            v = fma(s[k], A[k], v)
        v = fma(buf[i], d8, v)
        u = s[0] * B[0]
        for k in range(1, n):
            u = fma(s[k], B[k], u)
        bit = 1 if v >= 0.0 else 0
        qq = 1.0 if v < 0.0 else -1.0
        tot = ((u + v) + qq) * leak
        s = [tot] + s[:n - 1]
        bits.append(bit)
        if not (abs(tot) < guard):
            return bits, float("inf"), i
    return bits, max(abs(x) for x in s), len(bits)


def recover(bits, os_=16):
    x = 2.0 * np.asarray(bits, dtype=np.float64) - 1.0
    k = np.ones(os_) / os_
    y = np.convolve(x, k, mode="same")[::os_]
    return y


def measure(y, sr=SYSR, tone=TONE):
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / sr)
    band = (fr >= 20) & (fr <= 20000)
    near = np.abs(fr - tone) < 25
    k = int(np.argmax(np.where(near, sp, 0.0)))
    t = float(sp[k])
    resid = float(np.sqrt((sp[band & ~near] ** 2).sum()))
    pk = float(sp[band & ~near].max())
    pkf = float(fr[band & ~near][np.argmax(sp[band & ~near])])
    return t, resid, (20 * np.log10(t / resid) if resid > 0 else float("inf")), pk, pkf


if __name__ == "__main__":
    nfr = 4096
    t = np.arange(nfr) / SYSR
    print("%7s %5s %6s %11s %10s %9s %10s %9s"
          % ("peak", "d8", "leak", "max|state|", "tone", "in-band", "SFSR", "peak Hz"))
    for peak in (1.0, 0.5, 0.25):
        buf = final_interp.interpolate(list(peak * np.sin(2 * np.pi * TONE * t)))
        for d8, leak in ((12.0, 1.0), (4.0, 1.0), (1.0, 1.0),
                         (12.0, 0.999), (12.0, 0.99), (4.0, 0.99)):
            bits, mq, n = quantize(buf, d8=d8, leak=leak, cap=32768)
            if not np.isfinite(mq):
                print("%7.3f %5.1f %6.3f %11s %10s %9s %10s %9s"
                      % (peak, d8, leak, "inf", "-", "-", "-", "-"))
                continue
            y = recover(bits)
            tt, resid, s, pk, pkf = measure(y)
            print("%7.3f %5.1f %6.3f %11.4g %10.5f %9.3e %10.1f %9.1f"
                  % (peak, d8, leak, mq, tt, resid, s, pkf))