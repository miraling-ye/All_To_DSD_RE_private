"""Error feedback with an explicit IIR pole:  NTF(z) = z^-1 (1-z^-1)^N / (1 - d z^-1).

Derivation.  With  e[n] = y[n] - bit[n],  y = v + in  and  V = F E:

    NTF = transfer from E to Y = V/E = F

so choose the feedback path as a one-pole IIR whose numerator is the Nth
difference shifted by one sample:

    F(z) = G(z) / (1 - d z^-1),   G(z) = sum_{k=0..N} (-1)^k C(N,k) z^-(k+1)
    NTF  = z^-1 (1-z^-1)^N / (1 - d z^-1)

NTF has an exact Nth-order zero at DC while every *state* pole sits at z = d,
strictly inside the circle.  In band |NTF| ~ (2 sin w)^N / (1-d).

    v[n] = sum_k g[k]*e[n-1-k] + d*v[n-1]
    bit  = (v[n] + gain*in[n]) >= 0
    e[n] = v[n] + gain*in[n] - (2*bit-1)
"""
import sys

import numpy as np

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
FS = 2822400.0


def _binom(n, k):
    r = 1.0
    for i in range(k):
        r = r * (n - i) / (i + 1)
    return r


def gcoef(N):
    return [((-1.0) ** k) * _binom(N, k) for k in range(N + 1)]


def sim(N, d, u, gain=1.0, limit=32.0):
    g = gcoef(N)
    M = N + 1
    e = [0.0] * M
    vp = 0.0
    out = np.empty(len(u), dtype=np.int8)
    worst = 0.0
    for n in range(len(u)):
        v = vp
        for k in range(M):
            v += g[k] * e[k]
        y = v + gain * u[n]
        bit = 1 if y >= 0.0 else 0
        en = y - (2.0 * bit - 1.0)
        for k in range(M - 1, 0, -1):
            e[k] = e[k - 1]
        e[0] = en
        vp = d * v
        w = abs(en) if abs(en) > abs(v) else abs(v)
        if w > worst:
            worst = w
        if not np.isfinite(w) or worst > limit:
            return None, worst
        out[n] = bit
    return out, worst


def sfsr(bits, tone=1000.0):
    x = 2.0 * bits.astype(np.float64) - 1.0
    nfft = 1 << int(np.ceil(np.log2(len(x) * 1.25)))
    X = np.fft.rfft(x, nfft)
    X[np.fft.rfftfreq(nfft, 1.0 / FS) > 23000.0] = 0.0
    y = np.fft.irfft(X, nfft)[:len(x)]
    y = y[:len(x) // 64 * 64].reshape(-1, 64).mean(axis=1)
    w = np.hanning(len(y))
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr2 = np.fft.rfftfreq(len(y), 64.0 / FS)
    band = (fr2 >= 20) & (fr2 <= 20000)
    near = np.abs(fr2 - tone) < 30
    k = int(np.argmax(np.where(near, sp, 0)))
    return 20 * np.log10(sp[k] / max(np.sqrt((sp[band & ~near] ** 2).sum()), 1e-30))


print("%3s %5s  %-24s %s" % ("N", "d", "max|s| @-6/-26/-40 dBFS", "SFSR dB @-6/-26/-40 dBFS"))
best = None
for N in (1, 2, 3, 4, 5, 6):
    for d in (0.0, 0.2, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9):
        row, sfs = [], []
        ok = True
        for lvl in (0.5, 0.05, 0.01):
            b, w = sim(N, d, lvl * np.sin(2 * np.pi * 1000.0 * np.arange(1_000_000) / FS + 0.3))
            row.append("%8.3g" % w if b is None else "%8.4f" % w)
            if b is None:
                ok = False
                sfs.append("   --  ")
            else:
                v = sfsr(b)
                sfs.append("%6.1f" % v)
                if best is None or (ok and v > best[0]):
                    best = (v, N, d)
        print("%3d %5.2f  %s   %s" % (N, d, " ".join(row), " ".join(sfs)))
print("\nbest: %.1f dB at N=%d d=%.2f" % best if best else "\nnone stable")