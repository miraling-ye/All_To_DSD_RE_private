"""Test all three shaper rows with the verified quantiser model.

shaper 2 (factory default) is the one that was never tried:
    A = [ 0.802319609916744, -2.100688172255984,  1.8589343651600601, -0.55437442828602768]
    B = [ 3.1969667828000001, -3.8978846131775038, 2.1403520275566841, -0.44562557171397232]
    A+B = [3.999286392716744, -5.998572785433488, 3.999286392716744, -1.0]  = 1-(1-z^-1)^4
"""
import sys
from fractions import Fraction as FR

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import final_interp

FS = 2822400.0
SYSR = 176400.0
K_OVER = 16

ROWS = {
    "shaper1 (6 tap, default .rodata row)": (
        [0.816548258445458, -3.7393482705535, 6.87675865807705,
         -6.34586541253185, 2.9375122501329, -0.545510875177145],
        [5.1812493674, -11.2518431683112, 13.1100289679614,
         -8.64532602633286, 3.06028537571256, -0.454489124822854], 6),
    "shaper2 (4 tap, FACTORY DEFAULT)": (
        [0.802319609916744, -2.100688172255984, 1.8589343651600601, -0.55437442828602768],
        [3.1969667828000001, -3.8978846131775038, 2.1403520275566841, -0.44562557171397232], 4),
    "shaper0 (8 tap row in old source)": (
        [7.99675, -27.98079, 55.95198, -69.93598, 55.95193, -27.98079, 7.99680, -0.45648227028327693],
        [7.99675, -27.98079, 55.95198, -69.93598, 55.95193, -27.98079, 7.99680, -0.45648227028327693], 8),
}


def poles(A, B, n):
    c = [1.0] + [-(A[i] + B[i]) for i in range(n)]
    r = np.roots(c)
    return float(np.max(np.abs(r))) if len(r) else 0.0


def quantize(buf, A, B, d8, q5init, cap, guard=1e4):
    n = len(A)
    from fractions import Fraction as FR

    def fma(a, b, c):
        return float(FR(a) * FR(b) + FR(c))

    q = [0.0] * n
    q5 = q5init
    bits = []
    for i in range(min(cap, len(buf))):
        tbl = buf[i]
        v = q[0] * A[0]
        for k in range(1, n - 1):
            v = fma(q[k], A[k], v)
        if n >= 2:
            v = fma(tbl, d8, v) if n > 5 else fma(tbl, d8, v)
        v = fma(q5, A[n - 1], v)
        u = q[0] * B[0]
        for k in range(1, n - 1):
            u = fma(q[k], B[k], u)
        u = fma(q5, B[n - 1], u)
        bit = 1 if v >= 0.0 else 0
        qq = 1.0 if v < 0.0 else -1.0
        tot = (u + v) + qq
        q = [tot] + q[:n - 1]
        bits.append(bit)
        if not (abs(tot) < guard):
            return bits, float("inf")
    return bits, max(abs(x) for x in q)


def sfsr(bits, tone=1000.0):
    x = 2.0 * np.asarray(bits, dtype=np.float64) - 1.0
    if len(x) < 4096:
        return float("nan")
    nfft = 1 << int(np.ceil(np.log2(len(x) * 1.25)))
    X = np.fft.rfft(x, nfft)
    X[np.fft.rfftfreq(nfft, 1.0 / FS) > 22050.0] = 0.0
    y = np.fft.irfft(X, nfft)[:len(x)]
    y = y[:len(x) // 64 * 64].reshape(-1, 64).mean(axis=1)
    w = np.hanning(len(y))
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(len(y), 64.0 / FS)
    band = (fr >= 20) & (fr <= 20000)
    near = np.abs(fr - tone) < 30
    k = int(np.argmax(np.where(near, sp, 0)))
    return 20 * np.log10(sp[k] / max(np.sqrt((sp[band & ~near] ** 2).sum()), 1e-30))


if __name__ == "__main__":
    nfr = 2048
    t = np.arange(nfr) / SYSR
    for name, (A, B, n) in ROWS.items():
        print("=" * 96)
        print("%s   n=%d  sum(A)=%+.6f sum(B)=%.6f  max|pole|=%.4f"
              % (name, n, sum(A), sum(B), poles(A, B, n)))
        for peak in (1.0, 0.5, 0.25, 0.1):
            pcm = list(peak * np.sin(2 * np.pi * 1000.0 * t))
            buf = final_interp.interpolate(pcm)
            for d8 in (12.0, 4.0):
                bits, mq = quantize(buf, A, B, d8, 0.0, 30000)
                mb = sum(bits) / len(bits)
                s = "  --  " if not np.isfinite(mq) else "%6.1f" % sfsr(bits)
                print("   peak=%-5.2f d8=%-5.1f max|q|=%-11.4g mean_bit=%-7.4f SFSR=%s"
                      % (peak, d8, mq, mb, s))