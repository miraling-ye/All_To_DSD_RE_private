"""Validate a .dsf produced by flac2dsf.

  * parses the DSF header against the Sony DSF spec
  * reconstructs PCM from the 1-bit stream (brick-wall 20 kHz + decimate by L)
  * compares against the source PCM: level, delay, SNR
"""
import sys, struct
import numpy as np
import soundfile as sf


def read_dsf(path):
    d = open(path, 'rb').read()
    assert d[:4] == b'DSD ', 'not a DSF file'
    assert struct.unpack('<Q', d[4:12])[0] == 28, 'DSD chunk size != 28'
    filesz = struct.unpack('<Q', d[12:20])[0]
    metaoff = struct.unpack('<Q', d[20:28])[0]
    assert d[28:32] == b'fmt ', 'no fmt chunk'
    assert struct.unpack('<Q', d[32:40])[0] == 52, 'fmt chunk size != 52'
    ver, fid, chtype, ch, rate, bps = struct.unpack('<6I', d[40:64])
    samples = struct.unpack('<Q', d[64:72])[0]
    blk = struct.unpack('<I', d[72:76])[0]
    rsv = struct.unpack('<I', d[76:80])[0]
    assert d[80:84] == b'data', 'no data chunk'
    dsz = struct.unpack('<Q', d[84:92])[0]
    data = d[92:92 + dsz - 12]

    hdr = dict(ds_chunk=28, file_size=filesz, meta_offset=metaoff,
               fmt_size=52, version=ver, format=fid, chan_type=chtype,
               channels=ch, rate=rate, bps=bps, samples=samples,
               block_size=blk, reserved=rsv, data_size=dsz - 12,
               payload_bytes=len(data), actual_file_size=len(d))
    return hdr, data


def unpack(data, ch, blk, samples):
    nblk = len(data) // (blk * ch)
    n = min(samples, nblk * blk * 8)
    n -= n % (blk * 8)
    out = []
    for c in range(ch):
        bits = np.zeros(n, np.uint8)
        for k in range(n // (blk * 8)):
            raw = data[(k * ch + c) * blk:(k * ch + c + 1) * blk]
            bits[k * blk * 8:(k + 1) * blk * 8] = np.unpackbits(
                np.frombuffer(raw, np.uint8), bitorder='little')
        out.append(bits)
    return out


def reconstruct(bits, rate, L, band=20000.0):
    """brick-wall low pass at `band`, then average down by L"""
    n = len(bits)
    q = bits.astype(np.float64) * 2.0 - 1.0
    nfft = 1 << int(np.ceil(np.log2(n + 1)))
    Q = np.fft.rfft(q, nfft)
    f = np.fft.rfftfreq(nfft, 1.0 / rate)
    Q[f > band] = 0
    y = np.fft.irfft(Q, nfft)[:(n // L) * L]
    return y.reshape(-1, L).mean(1)


def main():
    dsf, ref = sys.argv[1], sys.argv[2]
    band = float(sys.argv[3]) if len(sys.argv) > 3 else 20000.0
    hdr, data = read_dsf(dsf)
    for k, v in hdr.items():
        print('  %-18s %s' % (k, v))
    assert hdr['file_size'] == hdr['actual_file_size'], \
        'file size field %d != actual %d' % (hdr['file_size'], hdr['actual_file_size'])

    L = hdr['rate'] // 44100 if 44100 else 64
    bits = unpack(data, hdr['channels'], hdr['block_size'], hdr['samples'])
    pcm, rate = sf.read(ref, dtype='float64', always_2d=True)
    if pcm.shape[1] < hdr['channels']:
        pcm = np.repeat(pcm[:, :1], hdr['channels'], axis=1)
    L = hdr['rate'] // rate

    print('  --- reconstruction vs source ---')
    for c in range(hdr['channels']):
        y = reconstruct(bits[c], hdr['rate'], L, band)
        ref_c = pcm[:, c]
        n = min(len(y), len(ref_c))
        # find the integer delay that best aligns (filter group delay)
        best = None
        for dly in range(0, 600):
            a = y[1000:n - dly]
            b = ref_c[1000 + dly:n]
            if len(a) != len(b) or len(a) < 1000:
                continue
            r = float(np.dot(a, b) / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-30))
            if best is None or r > best[1]:
                best = (dly, r)
        dly, corr = best
        a = y[2000:n - dly]
        b = ref_c[2000 + dly:n]
        g = float(np.dot(a, b) / (np.dot(b, b) + 1e-30))
        err = a - g * b
        rms = np.sqrt((b ** 2).mean())
        snr = 20 * np.log10(rms / max(1e-15, np.sqrt((err ** 2).mean())))
        print('  ch%d delay=%d corr=%.6f gain=%.5f  pointwise SNR=%6.1f dB  (n=%d)'
              % (c, dly, corr, g, snr, len(a)))
        if abs(corr) < 0.9:
            print('       note: low pointwise correlation is expected for broadband '
                  'material - the 1-bit shaped noise dominates sample-by-sample '
                  'error. Use tools\\sfsr_dsf.py (tone test) for the meaningful figure.')


if __name__ == '__main__':
    main()
