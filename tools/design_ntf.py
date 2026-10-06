import numpy as np
from math import comb

def ntf_differentiator(N, a):
    return [-comb(N, k) * (-a) ** k for k in range(1, N + 1)]      # taps of B(z)=1-NTF

def ntf_zeros(pairs, damp=1.0):
    """NTF(z) = prod_k (1 - 2 cos(th_k) z^-1 + damp^2 z^-2); returns taps of B = 1-NTF
    pairs = list of theta_k"""
    poly = np.array([1.0])
    for th in pairs:
        c = damp * np.cos(th)
        f = np.array([1.0, -2 * c, damp * damp])
        poly = np.convolve(poly, f)
    return list(-poly[1:])                                          # B = 1 - NTF

def simulate(u, g, f):
    N = len(f)
    e = [0.0] * N
    out = np.empty(len(u))
    for i, x in enumerate(u):
        t = g * x
        for k in range(N):
            t += f[k] * e[k]
        b = 1 if t >= 0 else 0
        q = 2 * b - 1
        e = [t - q] + e[:-1]
        out[i] = q
    return out, max(abs(v) for v in e)

fs, L = 44100, 64
fsd = fs * L
NP = 20
M = fs // 50 * NP * L
t = np.arange(M) / fsd
u = 0.999 * np.sin(2 * np.pi * 1000 * t)

def sfsr(f, g=-1.0, band=20000.0, guard=5):
    q, emax = simulate(u, g, f)
    if not np.all(np.isfinite(q)) or emax > 1e4:
        return None, emax
    P = np.abs(np.fft.rfft(q)) ** 2
    fr = np.fft.rfftfreq(M, 1.0 / fsd)
    sig = np.zeros(len(P), bool)
    h = 1
    while 1000.0 * h < band:
        i0 = int(round(1000.0 * h * M / fsd))
        sig[max(0, i0 - guard):i0 + guard + 1] = True
        h += 1
    ib = fr <= band
    return 10 * np.log10(P[sig & ib].sum() / max(P[ib & ~sig].sum(), 1e-30)), emax

def report(name, f):
    s, emax = sfsr(f)
    print('%-46s taps=%-3d %s' % (name, len(f),
          ('SFSR %6.1f dB  |e|max %.3g' % (s, emax)) if s is not None else 'UNSTABLE'))
    return s

print('--- reference: FiiO literal coefficients (N-th order differentiator) ---')
for N in (2, 4, 6, 8):
    for a in (1.0, 0.9, 0.8, 0.7, 0.6, 0.5):
        report('(1-%.2f z^-1)^%d' % (a, N), ntf_differentiator(N, a))

print()
print('--- NTFs with in-band zeros (damped 2nd-order sections) ---')
cands = {
    'zeros @ pi/3,2pi/3':            [np.pi / 3, 2 * np.pi / 3],
    'zeros @ pi/4,2pi/4,3pi/4':      [np.pi / 4, 2 * np.pi / 4, 3 * np.pi / 4],
    'zeros @ pi/4..4pi/4':           [np.pi / 4, 2 * np.pi / 4, 3 * np.pi / 4, 4 * np.pi / 4],
    'zeros @ pi/6..5pi/6':           [np.pi / 6, 2 * np.pi / 6, 3 * np.pi / 6, 4 * np.pi / 6, 5 * np.pi / 6],
    'zeros @ 0.5pi/2,pi/2,1.5pi/2':  [0.5 * np.pi / 2, np.pi / 2, 1.5 * np.pi / 2],
}
for name, pairs in cands.items():
    for damp in (1.0, 0.98, 0.95, 0.9, 0.85):
        report('%s damp=%.2f' % (name, damp), ntf_zeros(pairs, damp))
