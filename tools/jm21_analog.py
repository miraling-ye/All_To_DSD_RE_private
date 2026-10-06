# -*- coding: utf-8 -*-
"""First real JM21 analog measurement: play a known PCM into the JM21 over USB
DAC while recording its line output into the PC line-in.

Chain:
    PC --USB--> JM21 (USB DAC, All-To-DSD ?) --3.5mm--> PC line-in

We do not yet know whether All-To-DSD is currently ON or OFF -- and that is
itself informative: with it ON the analog output noise is very low and the
spectrum is noise-shaped; with it OFF the DAC is just passing PCM and the noise
is far higher.  So this run also tells us which state the device is in.
"""
import os
import sys
import time

import numpy as np
import sounddevice as sd

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

OUT_IDX = 24            # 扬声器 (FiiO M series), WASAPI
IN_IDX = 30             # 线路输入 (2- Realtek(R) Audio), WASAPI
RATE = 192000
CH = 2
A1 = r"C:\Users\18785\AppData\Local\Temp\opencode\a1"
GUARD = 1.0             # discard the first second (open transient)


def read_wav_mono24(p):
    """minimal signed-24-bit WAV reader -> float64 mono"""
    import struct
    d = open(p, "rb").read()
    assert d[:4] == b"RIFF" and d[8:12] == b"WAVE"
    i, fmt = 12, None
    while i < len(d) - 8:
        tag = d[i:i + 4]
        sz = struct.unpack("<I", d[i + 4:i + 8])[0]
        if tag == b"fmt ":
            fmt = struct.unpack("<HHIIHH", d[i + 8:i + 8 + 16])
        elif tag == b"data":
            raw = d[i + 8:i + 8 + sz]
            break
        i += 8 + sz + (sz & 1)
    ch, sr = fmt[1], fmt[2]
    b = len(raw) // (3 * ch)
    a = np.zeros(b, dtype=np.int64)
    for k in range(b):
        for c in range(ch):
            off = (k * ch + c) * 3
            v = raw[off] | (raw[off + 1] << 8) | (raw[off + 2] << 16)
            if v & 0x800000:
                v -= 0x1000000
            a[k] = v
    return a / 8388608.0, sr


def probe_formats():
    print("=== FiiO render endpoint: which formats actually open? ===")
    for r in (44100, 48000, 88200, 96000, 176400, 192000, 352800, 384000):
        for dt in ("float32", "int32"):
            try:
                st = sd.OutputStream(device=OUT_IDX, samplerate=r, channels=CH,
                                     dtype=dt,
                                     extra_settings=sd.WasapiSettings(
                                         exclusive=True, auto_convert=False))
                got = st.samplerate
                st.close()
                print("   %6d Hz %-8s OK (got %d)" % (r, dt, got))
                break
            except Exception as e:
                msg = str(e).replace("\n", " ")[:52]
                print("   %6d Hz %-8s -- %s" % (r, dt, msg))


def play_and_record(wav_path, seconds=12.0):
    x, sr = read_wav_mono24(wav_path)
    print("\n=== %s ===" % os.path.basename(wav_path))
    print("   source: %d Hz, peak %.4f (%+.1f dBFS)"
          % (sr, float(np.max(np.abs(x))),
             20 * np.log10(float(np.max(np.abs(x))) + 1e-30)))
    need = int(RATE * seconds)
    reps = int(np.ceil(need / len(x)))
    sig = np.tile(x, reps)[:need]
    stereo = np.column_stack([sig, sig]).astype(np.float32)

    ws = sd.WasapiSettings(exclusive=True, auto_convert=False)
    rec = sd.InputStream(device=IN_IDX, samplerate=RATE, channels=CH,
                         dtype="float32", extra_settings=ws)
    with rec:
        # BOTH streams must be exclusive: opening a shared output while an
        # exclusive input is open fails with PaErrorCode -9997.
        play = sd.OutputStream(device=OUT_IDX, samplerate=sr, channels=CH,
                               dtype="float32", extra_settings=ws)
        with play:
            chunks = []
            pos = 0
            t0 = time.time()
            while pos < need:
                n = min(32768, need - pos)
                play.write(stereo[pos:pos + n])
                b, of = rec.read(n)
                if of:
                    play.abort(); rec.abort()
                    raise SystemExit("record overrun")
                chunks.append(b.copy())
                pos += n
            print("   played+recorded %d frames (%.1f s) in %.1f s wall"
                  % (pos, pos / RATE, time.time() - t0))
    return np.concatenate(chunks, axis=0), RATE


def analyse(x, sr, tone=1000.0):
    g = int(GUARD * sr)
    x = x[g:]
    print("   analysed %.2f s (first %.1f s discarded)" % (len(x) / sr, GUARD))
    for c in range(x.shape[1]):
        y = x[:, c]
        rms = float(np.sqrt(np.mean(y ** 2)))
        print("   ch%d RMS %7.2f dBFS   peak %7.2f dBFS"
              % (c, 20 * np.log10(rms + 1e-30),
                 20 * np.log10(float(np.max(np.abs(y))) + 1e-30)))
    y = x.mean(axis=1)
    np.save(r'C:\Users\18785\AppData\Local\Temp\opencode\jm21_last.npy', x)
    n = len(y)
    w = np.hanning(n)
    sp = np.abs(np.fft.rfft(y * w)) * 2.0 / w.sum()
    fr = np.fft.rfftfreq(n, 1.0 / sr)

    m0 = fr > 20
    idx = np.argsort(np.where(m0, sp, 0.0))[::-1][:12]
    seen = []
    print('   top spectral peaks:')
    for i in sorted(idx):
        if any(abs(fr[i]-f0) < 40 for f0 in seen):
            continue
        seen.append(fr[i])
        print('      %9.1f Hz  %7.2f dBFS' % (fr[i], 20*np.log10(sp[i]+1e-30)))
    k = int(np.argmin(np.abs(fr - tone)))
    lo, hi = max(0, k - 5), min(len(sp), k + 6)
    fund = float(sp[lo:hi].max())
    print("   %g Hz fundamental: %.4f dBFS" % (tone, 20 * np.log10(fund + 1e-30)))
    band = (fr >= 20) & (fr <= 20000)
    near = np.abs(fr - tone) < 25
    resid = float(np.sqrt((sp[band & ~near] ** 2).sum()))
    print("   in-band (20-20k, tone notched): %.2f dBFS" % (20 * np.log10(resid + 1e-30)))
    print("   SFSR vs in-band noise: %.1f dB" % (20 * np.log10(fund / max(resid, 1e-30))))
    print("   band noise (dBFS):")
    cells = []
    for a, b in [(20, 250), (250, 1000), (1000, 4000), (4000, 8000),
                 (8000, 12000), (12000, 16000), (16000, 20000),
                 (20000, 30000), (30000, 44000), (44000, 60000),
                 (60000, 80000), (80000, sr / 2)]:
        m = (fr >= a) & (fr < min(b, sr / 2))
        if not m.any():
            continue
        cells.append("%dk-%dk:%.1f" % (a // 1000, int(min(b, sr / 2) // 1000),
                                      10 * np.log10((sp[m] ** 2).sum() + 1e-30)))
    for i in range(0, len(cells), 4):
        print("      " + "   ".join(cells[i:i + 4]))
    return fund, resid


if __name__ == "__main__":
    probe_formats()
    for name in ("silence_192000.wav", "1k_-60dBFS_192000.wav", "1k_-6dBFS_192000.wav"):
        p = os.path.join(A1, name)
        if not os.path.exists(p):
            print("\nmissing %s -- run tools/gen_a1.py" % p)
            continue
        try:
            x, sr = play_and_record(p)
            analyse(x, sr)
        except SystemExit as e:
            print("   FAILED: %s" % e)
        except Exception as e:
            print("   ERROR: %s" % str(e).replace("\n", " ")[:120])
