"""Find the operating level at which the reconstructed core produces a proper
1-bit stream, using the verified models only (no Unicorn)."""
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"C:\Users\18785\AppData\Local\Temp\opencode")
import final_interp
import uc_quant

FS = 2822400.0
PCM_RATE = 176400.0
K_OVER = 16


def quantize(buf, nframes, d8=12.0, cap=None, q5init=0.0, guard=1e6):
    C = uc_quant.C
    A = [C["A%d" % i] for i in range(6)]
    B = [C["B%d" % i] for i in range(6)]
    from fractions import Fraction as FR

    def fma(a, b, c):
        return float(FR(a) * FR(b) + FR(c))

    q = [0.0] * 5
    q5 = q5init
    bits = []
    m = nframes * K_OVER if cap is None else cap
    for i in range(min(m, len(buf))):
        tbl = buf[i]
        v = q[0] * A[0]
        v = fma(q[1], A[1], v); v = fma(q[2], A[2], v); v = fma(q[3], A[3], v)
        v = fma(q[4], A[4], v); v = fma(tbl, d8, v); v = fma(q5, A[5], v)
        u = q[0] * B[0]
        u = fma(q[1], B[1], u); u = fma(q[2], B[2], u); u = fma(q[3], B[3], u)
        u = fma(q[4], B[4], u); u = fma(q5, B[5], u)
        bit = 1 if v >= 0.0 else 0
        qq = 1.0 if v < 0.0 else -1.0
        tot = (u + v) + qq
        q = [tot, q[0], q[1], q[2], q[3]]
        bits.append(bit)
        if not (abs(tot) < guard):
            return bits, float("inf")
    return bits, max(abs(x) for x in q)


def sfsr(bits, tone=1000.0):
    x = 2.0 * np.asarray(bits, dtype=np.float64) - 1.0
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
    t = np.arange(nfr) / PCM_RATE
    print("%8s %8s %6s %12s %10s %8s" % ("peak", "slot5", "d8", "max|q|", "mean bit", "SFSR"))
    for peak in (1.0, 0.5):
        pcm = list(peak * np.sin(2 * np.pi * 1000.0 * t))
        buf = final_interp.interpolate(pcm)
        for q5 in (0.0, 0.5, 1.0, 1.5, 2.0, -1.0):
            bits, mq = quantize(buf, nfr, d8=12.0, q5init=q5)
            mb = sum(bits) / len(bits)
            s = "--" if not np.isfinite(mq) else "%.1f" % sfsr(bits)
            print("%8.3f %8.2f %6.1f %12.4g %10.4f %8s"
                  % (peak, q5, 12.0, mq, mb, s))