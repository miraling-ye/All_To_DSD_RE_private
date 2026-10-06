"""Optimise the FIR error-feedback NTF by placing its roots in the complex plane.

For the FIR error-feedback topology actually implemented in Modulator:

    F(z) = sum_{k=0..N-1} f[k] z^-(k+1)        (f[0] acts on the previous error)
    NTF  = 1 - F = sum_{k=0..N} c[k] z^-k,  c[0] = 1,  f[k] = -c[k+1]

The roots of NTF *are* the closed-loop poles, so the leaky family
NTF = (1 - a z^-1)^N - which stacks all N of them on the positive real axis at
z = a - wastes most of the available damping and caps the DC null at
(1-a)^N (~-32 dB at a = 0.6).  Letting the roots have complex angles buys a much
lower in-band NTF for the same maximum pole radius.

Constrained:  every root inside |z| <= RMAX, and |NTF| <= HMAX above 30 kHz so
the loop gain stays bounded where the eye lives.  Every candidate is then run
through the exact 1-bit simulation before being reported.
"""
import sys
import time

import numpy as np
from scipy.optimize import minimize

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

FS = 2822400.0
RMAX = 0.95
HMAX = 1.6
FB = np.geomspace(20.0, 20000.0, 300)
FBW = 2.0 * np.pi * FB / FS
FW = np.geomspace(30000.0, 1.4112e6, 400)
FWW = 2.0 * np.pi * FW / FS


def ev(p, w):
    out = np.zeros_like(w, dtype=complex)
    for k in range(len(p)):
        out += p[k] * w ** k
    return out


def ok(p):
    return abs(p[0] - 1.0) < 1e-9


def ntf(p, w):
    return np.abs(ev(p, np.exp(-1j * w)))


def cost(p):
    if not ok(p):
        return 1e4
    r = np.roots(p[::-1])
    r = r[np.abs(r) > 1e-10]
    if len(r) == 0:
        return 1e4
    rm = float(np.max(np.abs(r)))
    if rm > RMAX:
        return 500.0 + 4000.0 * (rm - RMAX)
    h = ntf(p, FWW).max()
    if h > HMAX:
        return 500.0 + 4000.0 * (h - HMAX)
    return float(20.0 * np.log10(np.maximum(ntf(p, FBW).max(), 1e-15)))


def taps(p):
    return [-p[k] for k in range(1, len(p))]


def sim(f, u, gain=1.0, limit=16.0):
    n = len(f)
    e = [0.0] * n
    out = np.empty(len(u), dtype=np.int8)
    worst = 0.0
    for i in range(len(u)):
        t = gain * u[i]
        for k in range(n):
            t += f[k] * e[k]
        b = 1 if t >= 0.0 else 0
        en = t - (2.0 * b - 1.0)
        for k in range(n - 1, 0, -1):
            e[k] = e[k - 1]
        e[0] = en
        w = abs(en)
        if w > worst:
            worst = w
        if not np.isfinite(w) or worst > limit:
            return None, worst
        out[i] = b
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


t0 = time.time()
rng = np.random.default_rng(5)
results = []
for N in (4, 6, 8, 10, 12):
    best = None
    for trial in range(40):
        p0 = np.concatenate(([1.0], rng.normal(0, 2.0, N)))
        r = minimize(cost, p0, method="Nelder-Mead",
                     options={"maxiter": 3000, "xatol": 1e-5, "fatol": 1e-5})
        c = cost(r.x)
        if best is None or c < best[0]:
            best = (c, r.x)
    c, p = best
    roots = np.roots(p[::-1])
    f = taps(p)
    row = "N=%2d  in-band NTF %7.2f dB   pole radius %.4f   |NTF|>30k %.3f  [%.0fs]" % (
        N, c, float(np.max(np.abs(roots))), ntf(p, FWW).max(), time.time() - t0)
    print(row, flush=True)
    # verify in the exact 1-bit simulation at three levels
    outs = []
    for lvl in (0.25, 0.05, 0.01):
        b, w = sim(f, lvl * np.sin(2 * np.pi * 1000.0 * np.arange(1_000_000) / FS + 0.3))
        outs.append("%8.3g" % w if b is None else "%6.1f dB" % sfsr(b))
    print("       simulated: %s" % "  ".join(outs), flush=True)
    results.append((c, N, p, f))

results.sort(key=lambda r: r[0])
print("\nbest: N=%d  analytic in-band NTF %.2f dB" % (results[0][1], results[0][0]))
p = results[0][2]
print("  c = [%s]" % ", ".join("%.9f" % v for v in p))
print("  f = [%s]" % ", ".join("%.9f" % v for v in results[0][3]))
print("  sum(c) = %.3e   (DC null depth %.2f dB)" % (p.sum(), 20 * np.log10(abs(p.sum()))))