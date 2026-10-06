import numpy as np
from math import comb

def taps(N, a):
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

fs, L = 44100, 64
fsd = fs * L
# exactly 20 audio periods of a 1 kHz tone -> no window needed
NP = 20
M = fs // 50 * NP * L            # 2^16 * 20 samples
t = np.arange(M) / fsd
u = 0.999 * np.sin(2 * np.pi * 1000 * t)
print('DSD samples =', M, ' audio frames =', M // L)

def sfsr(f, g=-1.0):
    q, emax = sim(u, g, f)
    if not np.all(np.isfinite(q)) or emax > 1e5:
        return None
    Q = np.fft.rfft(q)
    fr = np.fft.rfftfreq(M, 1.0 / fsd)
    tone = Q.copy()
    # tone + harmonics
    mask = np.ones(len(Q), bool)
    for h in range(1, 60):
        f0 = 1000.0 * h
        if f0 > fsd / 2:
            break
        i0 = int(round(f0 * M / fsd))
        mask[max(0, i0 - 4):i0 + 5] = False
    noise = Q * mask
    inb = fr <= 20000
    tone_p = (np.abs(tone[inb]) ** 2).sum()
    noise_p = (np.abs(noise[inb]) ** 2).sum()
    return 10 * np.log10(tone_p / max(noise_p, 1e-30)), emax

rows = []
for Nn in (1, 2, 3, 4, 5, 6):
    for a in (1.0, 0.99, 0.97, 0.95, 0.9, 0.85, 0.8, 0.75, 0.7, 0.6, 0.5):
        f = taps(Nn, a)
        r = sfsr(f)
        if r is None:
            print('N=%d a=%.2f  UNSTABLE' % (Nn, a)); continue
        s, emax = r
        rows.append((s, Nn, a, emax))
        print('N=%d a=%.2f  SFSR %6.1f dB   |e|max %9.4g' % (Nn, a, s, emax))
rows.sort(reverse=True)
print('\nBEST:')
for s, Nn, a, emax in rows[:8]:
    print('  N=%d leak=%.2f  SFSR=%.1f dB  |e|max=%.4g' % (Nn, a, s, emax))
