import sys, numpy as np, soundfile as sf
sys.path.insert(0, r'H:\ALL_TO_DSD\tools')
from verify_dsf import read_dsf, unpack, reconstruct

t = r'C:\Users\18785\AppData\Local\Temp\opencode\d2d'
for a in ('a100', 'a50', 'a10'):
    hdr, data = read_dsf(r'%s\tone%s.dsf' % (t, a))
    bits = unpack(data, hdr['channels'], hdr['block_size'], hdr['samples'])
    pcm, rate = sf.read(r'%s\tone%s.flac' % (t, a), dtype='float64')
    L = hdr['rate'] // rate
    y = reconstruct(bits[0], hdr['rate'], L)
    d = 15
    n = min(len(y), len(pcm))
    aa = y[20000:n - 2000]
    b = pcm[20000 + d:n - 2000 + d]
    g = float(np.dot(aa, b) / (np.dot(b, b) + 1e-30))
    e = aa - g * b
    print('%-5s input_rms=%.4f  gain=%.5f (%+.3f dB)  SNR=%5.1f dB'
          % (a, np.sqrt((b ** 2).mean()), g, 20 * np.log10(g),
             20 * np.log10(np.sqrt((b ** 2).mean()) / max(1e-15, np.sqrt((e ** 2).mean())))))
