"""Design + verify the device's IIR A/B loop.

Exact per-sample structure (get_pcm2dsd_data, 0x1a388):

    S = [s0, s1, s2, s3, s4, sv]                 sv holds v[n-1]
    v  = a0*s0 + a1*s1 + a2*s2 + a3*s3 + a4*s4 + a5*sv
    bit = (v >= 0);   q = (v < 0) ? +1 : -1
    un = in + b0*s0 + b1*s1 + b2*s2 + b3*s3 + b4*s4 + b5*sv + v + q
    S <- [un, s0, s1, s2, s3, v]

v is computed from the *old* state, so there is no algebraic loop.  With
x = un and

    A'(z) = sum_{i=1..5} a[i-1] z^-i ,  B'(z) = sum_{i=1..5} b[i-1] z^-i

the loop gain and NTF are

    D(z) = (1-B')(1-a5 z^-1) - (1+b5 z^-1) A'
    L(z) = A' / D          NTF = 1 - L

and stability means every root of D(z^-1) = 0 lies inside the unit circle.
The analytic NTF is cross-checked against the exact simulation before any
optimisation result is trusted.
"""
import sys
import time

import numpy as np
from scipy.optimize import minimize

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

FS = 2822400.0
F = np.geomspace(10.0, 20000.0, 300)
FW = np.geomspace(5.0, 1.4112e6, 1200)          # full band, for the Lee check
W = 2.0 * np.pi * F / FS
ZW = np.exp(-1j * W)
ZWF = np.exp(-1j * 2.0 * np.pi * FW / FS)

# p layout: [a0..a4, a5, b0..b4, b5]
LO = np.array([-60] * 5 + [-0.9] + [-60] * 5 + [-3.0])
HI = np.array([60] * 5 + [0.9] + [60] * 5 + [3.0])
STAB = 1.03


def split(p):
    return p[0:5], p[5], p[6:11], p[11]


def dpoly(p):
    a, a5, b, b5 = split(p)
    Ap = np.concatenate(([0.0], a))       # A' indexed by delay 1..5
    Bp = np.concatenate(([0.0], b))
    c1 = np.zeros(6)
    c1[0] = 1.0
    c1[1:6] = -Bp[1:6]
    c2 = np.array([1.0, -a5])
    m1 = np.convolve(c1, c2)              # (1-B')(1-a5 z^-1)
    c3 = np.zeros(7)
    c3[0] = 0.0
    for k in range(1, 6):
        c3[k] = Ap[k] + (b5 * Ap[k - 1] if k >= 1 else 0.0)
    c3[6] = b5 * Ap[5]
    return m1 - c3


def ntf(p):
    D = dpoly(p)
    a = p[0:5]
    Ap = np.exp(-1j * W)
    num = sum(a[i - 1] * Ap ** i for i in range(1, 6))
    return np.abs(1.0 - num / Dpoly_at(D, Ap))


def Dpoly_at(D, z):
    return sum(D[k] * z ** k for k in range(len(D)))


def margin(p):
    D = dpoly(p)
    r = np.roots(D[::-1])                 # D(z^-1)=0  ->  poly in z
    r = r[np.abs(r) > 1e-12]
    if len(r) == 0:
        return 0.0
    return 1.0 / float(np.max(np.abs(r)))


def cost(p):
    m = margin(p)
    if m < STAB:
        return 500.0 + 3000.0 * (STAB - m)
    D = dpoly(p)
    num = sum(p[i - 1] * ZW ** i for i in range(1, 6))
    den = Dpoly_at(D, ZW)
    L = np.abs(sum(p[i-1]*ZWF**i for i in range(1,6)) / Dpoly_at(D, ZWF))
    # Lee's criterion generalised: |L| must stay bounded over the *whole* band,
    # otherwise the 1-bit loop rails even though the linear poles are fine.
    if L.max() > 1.35:
        return 500.0 + 3000.0 * (L.max() - 1.35)
    if L.min() < 0.05:
        return 500.0 + 3000.0 * (0.05 - L.min())
    return float(20.0 * np.log10(np.maximum(ntf(p).max(), 1e-15)))


def sim(p, u, limit=64.0):
    a, a5, b, b5 = split(p)
    s0 = s1 = s2 = s3 = s4 = 0.0
    sv = 0.0
    out = np.empty(len(u), dtype=np.int8)
    worst = 0.0
    for n in range(len(u)):
        v = a[0] * s0 + a[1] * s1 + a[2] * s2 + a[3] * s3 + a[4] * s4 + a5 * sv
        q = 1.0 if v < 0.0 else -1.0
        un = u[n] + b[0] * s0 + b[1] * s1 + b[2] * s2 + b[3] * s3 + b[4] * s4 + b5 * sv + v + q
        out[n] = 1 if v >= 0.0 else 0
        w = abs(un) if abs(un) > abs(v) else abs(v)
        if w > worst:
            worst = w
        if not np.isfinite(w) or worst > limit:
            return None, worst
        s4, s3, s2, s1, s0, sv = s3, s2, s1, s0, un, v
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


# ---- cross-check the analytic NTF against the exact simulation -------------
# a plain second-order-difference 1-bit modulator: NTF must come out as 1 - z^-2
_p = np.zeros(12)
_p[1] = 1.0
_u = 0.25 * np.sin(2 * np.pi * 1000.0 * np.arange(2_000_000) / FS + 0.3)
_b, _w = sim(_p, _u)
_z = np.exp(-2j * np.pi * 1000.0 / FS)
print("cross-check on a pure 1-bit 2nd difference:")
print("  analytic |NTF| @1 kHz = %.2f dB, @10 kHz = %.2f dB"
      % (20 * np.log10(abs(1 - _z ** 2)), 20 * np.log10(abs(1 - np.exp(-2j * np.pi * 10000.0 / FS) ** 2))))
print("  computed by design3   = %.2f dB, %.2f dB"
      % tuple(20 * np.log10(ntf(_p)[np.argmin(abs(F - x))]) for x in (1000, 10000)))
print("  simulated: max|s| = %.4g   SFSR = %.1f dB" % (_w, sfsr(_b)))

t0 = time.time()
rng = np.random.default_rng(23)
best = None
for it in range(120):
    p0 = LO + rng.random(12) * (HI - LO)
    r = minimize(cost, p0, method="L-BFGS-B", bounds=list(zip(LO, HI)),
                 options={"maxiter": 500})
    c = cost(r.x)
    if best is None or c < best[0]:
        best = (c, r.x)
        print("  restart %3d  cost %8.2f  NTFmax %7.2f dB  margin %.4f  [%.0fs]"
              % (it, c, 20 * np.log10(ntf(r.x).max()), margin(r.x), time.time() - t0), flush=True)

c, p = best
a, a5, b, b5 = split(p)
n = ntf(p)
print("\nbest design (%.0f s)" % (time.time() - t0))
print("  worst in-band |NTF| %.2f dB   pole margin %.4f" % (20 * np.log10(n.max()), margin(p)))
for x in (20, 100, 1000, 5000, 20000):
    print("    |NTF| @%6d Hz = %7.2f dB" % (x, 20 * np.log10(n[np.argmin(abs(F - x))])))

for lvl, lbl in ((0.5, "-6 dBFS"), (0.05, "-26 dBFS"), (0.01, "-40 dBFS")):
    u = lvl * np.sin(2 * np.pi * 1000.0 * np.arange(2_000_000) / FS + 0.3)
    bits, w = sim(p, u)
    if bits is None:
        print("  %-8s DIVERGES (max|s| = %.3g)" % (lbl, w))
    else:
        print("  %-8s max|s| = %8.4g   SFSR = %.1f dB" % (lbl, w, sfsr(bits)))

print("\n  A = [%s]" % ", ".join("%.12g" % v for v in list(a) + [a5]))
print("  B = [%s]" % ", ".join("%.12g" % v for v in list(b) + [b5]))
print("  A arr = { %s };" % ", ".join("%.17g" % v for v in list(a) + [a5]))
print("  B arr = { %s };" % ", ".join("%.17g" % v for v in list(b) + [b5]))