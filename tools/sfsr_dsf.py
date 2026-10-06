"""Spurious-free dynamic range of a DSF produced by flac2dsf.

Reads the 1-bit DSD stream (LSB-first, 4096-byte blocks interleaved per frame),
assumes it carries a full-scale 1 kHz tone, and measures tone power vs. all other
energy inside the audio band.
"""
import sys, struct
import numpy as np


def read_dsd_bits(path):
    d = open(path, 'rb').read()
    assert d[:4] == b'DSD ', 'not a DSF file'
    assert struct.unpack('<Q', d[4:12])[0] == 28, 'bad DSD chunk size'
    filesize = struct.unpack('<Q', d[12:20])[0]
    metaoff = struct.unpack('<Q', d[20:28])[0]
    assert d[28:32] == b'fmt ' and struct.unpack('<Q', d[32:40])[0] == 52, 'bad fmt chunk'
    chtype = struct.unpack('<I', d[48:52])[0]
    ch = struct.unpack('<I', d[52:56])[0]
    rate = struct.unpack('<I', d[56:60])[0]
    bps = struct.unpack('<I', d[60:64])[0]
    samples = struct.unpack('<Q', d[64:72])[0]
    blk = struct.unpack('<I', d[72:76])[0]
    assert d[80:84] == b'data'
    dsz = struct.unpack('<Q', d[84:92])[0]
    data = d[92:92 + dsz - 12]
    assert bps == 1 and blk == 4096, 'unexpected fmt'
    assert 92 + dsz - 12 <= len(d), 'data chunk overruns file'
    nframes = len(data) // (blk * ch)
    n = min(samples, nframes * blk * 8)
    n -= n % (blk * 8)
    out = []
    for c in range(ch):
        bits = np.zeros(n, np.uint8)
        for k in range(n // (blk * 8)):
            raw = data[(k * ch + c) * blk:(k * ch + c + 1) * blk]
            bits[k * blk * 8:(k + 1) * blk * 8] = np.unpackbits(
                np.frombuffer(raw, np.uint8), bitorder='little')
        out.append(bits)
    meta = dict(file_size=filesize, actual=len(d), meta_offset=metaoff,
                channel_type=chtype, block=blk, bps=bps)
    return out, rate, ch, meta


def sfsr(bits, rate, tone_hz=1000.0, band=20000.0, guard=5):
    n = len(bits)
    m = n                      # rectangular window; test tone is bin-aligned
    q = (bits[:m].astype(np.float64) * 2.0 - 1.0)
    P = np.abs(np.fft.rfft(q)) ** 2
    fr = np.fft.rfftfreq(m, 1.0 / rate)

    sig = np.zeros(len(P), bool)
    h = 1
    while tone_hz * h < band:
        i0 = int(round(tone_hz * h * m / rate))
        sig[max(0, i0 - guard):i0 + guard + 1] = True
        h += 1
    inband = fr <= band
    sp = P[sig & inband].sum()
    npow = P[inband & ~sig].sum()
    return 10 * np.log10(sp / max(npow, 1e-30)), P, fr, sp


def main():
    path = sys.argv[1]
    band = float(sys.argv[2]) if len(sys.argv) > 2 else 20000.0
    chans, rate, ch, meta = read_dsd_bits(path)
    print('%s  %d ch  %d Hz  %d bits/ch  chan_type=%d  filesize hdr=%d actual=%d  id3@%d'
          % (path, ch, rate, len(chans[0]), meta['channel_type'],
             meta['file_size'], meta['actual'], meta['meta_offset']))
    for c in range(ch):
        s, P, fr, sp = sfsr(chans[c], rate, band=band)
        print('  ch%d  SFSR = %6.1f dB   (mean q = %+.4f)' % (c, s, 2 * chans[c].mean() - 1))
        edges = [0, 100, 500, 900, 1100, 2000, 5000, 10000, 20000, 40000, 100000, 300000, rate / 2]
        parts = []
        for lo, hi in zip(edges, edges[1:]):
            sel = (fr >= lo) & (fr < hi)
            parts.append('%d-%d:%+.0f' % (lo, hi, 10 * np.log10(P[sel].sum() / max(sp, 1e-30))))
        print('       dB rel tone: ' + ' '.join(parts))


if __name__ == '__main__':
    main()
