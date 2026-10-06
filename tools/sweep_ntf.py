import numpy as np
from math import comb

def taps(N, a):
    """feedback taps for B(z) = 1 - (1 - a z^-1)^N   (NTF = (1 - a z^-1)^N)"""
    return [-comb(N, k) * (-a) ** k for k in range(1, N + 1)]

def sim(u, g, f):
    N = len(f)
    e = [0.0] * N
    out = np.empty(len(u))
    for i, x in enumerate(u):
        t = g * x
        for k in range(N):
            t += f[k] * e[k]
        q = 1.0 if t >= 0 else -1.0
        e = [t - q] + e[:-1]
        out[i] = q
    return out, max(abs(v) for v in e)

fs, L, DELAY = 44100, 64, 16
fds = fs * L
N = fs * 4
t = np.arange(N) / fs
rng = np.random.RandomState(0)
u = (0.45 * np.sin(2 * np.pi * 1000 * t) + 0.25 * np.sin(2 * np.pi * 7000 * t + 0.3)
     + 0.05 * np.sin(2 * np.pi * 15000 * t + 1.1) + 0.02 * rng.randn(N))

def measure(f, g=-1.0):
    q, emax = sim(u, g, f)
    if not np.all(np.isfinite(q)) or emax > 1e4:
        return None
    n = 1 << int(np.ceil(np.log2(len(q))))
    Q = np.fft.rfft(q, n)
    fr = np.fft.rfftfreq(n, 1.0 / fds)
    Q[fr > 20000] = 0
    y = np.fft.irfft(Q, n)[: (len(q) // L) * L].reshape(-1, L).mean(1)
    m = min(len(y), len(u) - DELAY)
    a, b = y[400:m], -u[400 + DELAY:m + DELAY]      # gain -1 -> DSD level is inverted
    rms = np.sqrt((b ** 2).mean())
    snr = 20 * np.log10(rms / max(1e-15, np.sqrt(((a - b) ** 2).mean())))
    return snr, emax

rows = []
for Nn in (1, 2, 3, 4, 5, 6, 7, 8):
    for a in (1.0, 0.99, 0.97, 0.95, 0.9, 0.85, 0.8, 0.75, 0.7, 0.65, 0.6, 0.5, 0.4):
        f = taps(Nn, a)
        r = measure(f)
        if r is None:
            continue
        snr, emax = r
        rows.append((snr, Nn, a, emax))
        print('N=%d a=%.2f   SNR %6.1f dB   |e|max %9.4g' % (Nn, a, snr, emax))
rows.sort(reverse=True)
print('\nBEST:')
for snr, Nn, a, emax in rows[:10]:
    print('  N=%d leak=%.2f  SNR=%.1f dB  |e|max=%.4g' % (Nn, a, snr, emax))
