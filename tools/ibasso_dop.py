"""Independent-DAC acceptance: feed the verified packed DSD64 stream to the
iBasso DC03 Pro (CS43131) over USB and capture the analog result.

Why: the digital chain is byte-exact, but nothing has shown the bitstream is
accepted by a DSD DAC other than the JM21's own internal one.  The iBasso is an
independent implementation, so this is a genuine portability check.

Bytes come from the C++ DSF DATA payload of analog/tone_m0.dsf
(1 kHz tone converted with --jm21 --jm21-mode 0 = the mode-0 DSD64 stream).

DoP framing is the main risk, so two variants are tried and judged by spectrum:
a correct framing gives a clean 1 kHz tone well above the floor; a wrong one
gives broadband garbage with no tone.
"""
import os
import sys
import time
import wave

import numpy as np
import sounddevice as sd
from scipy.signal import welch

sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
import parse_dsf

IBASSO, LINE_IN = 24, 28
CAP_RATE = 192000
DSF = r"H:\ALL_TO_DSD\analog\tone_m0.dsf"
WORK = r"H:\ALL_TO_DSD\analog"
BANDS = [(900, 1100), (2000, 20000), (10000, 20000), (20000, 40000),
         (40000, 80000), (80000, 96000)]
NPER = 262144


def dop_frames(packed, bits_per_frame, mode):
    n = len(packed) * 8 // bits_per_frame
    seq = np.arange(n, dtype=np.int64) * bits_per_frame
    acc = np.zeros(n, dtype=np.uint32)
    for b in range(bits_per_frame):
        s = seq + b
        sel, bi = s // 8, s % 8
        acc |= (((packed[sel].astype(np.uint32) >> (7 - bi)) & 1) << b).astype(np.uint32)
    w = acc if mode == 0 else (acc << (24 - bits_per_frame))
    out = np.zeros((n, 2), dtype=np.int32)
    out[:, 0] = out[:, 1] = w.astype(np.int32)
    return out


def write_wav(path, data, rate):
    with wave.open(path, "wb") as w:
        w.setnchannels(2); w.setsampwidth(4); w.setframerate(rate)
        w.writeframes(data.tobytes())


def play_capture(pcm, rate, secs=12.0):
    need = int(CAP_RATE * secs)
    wsin = sd.WasapiSettings(exclusive=True, auto_convert=False)
    wsout = sd.WasapiSettings(exclusive=True, auto_convert=False)
    cap = sd.InputStream(device=LINE_IN, samplerate=CAP_RATE, channels=2,
                         dtype="float32", extra_settings=wsin)
    chunks = []
    with cap:
        cap.start()
        out = sd.OutputStream(device=IBASSO, samplerate=rate, channels=2,
                              dtype="int32", extra_settings=wsout)
        with out:
            out.start()
            pos = 0
            while pos < len(pcm) and sum(len(c) for c in chunks) < need:
                out.write(pcm[pos:pos + 48000])
                pos += 48000
                d, _ = cap.read(48000)
                if d is not None and len(d):
                    chunks.append(d.copy())
            time.sleep(1.0)
            while sum(len(c) for c in chunks) < need:
                d, _ = cap.read(48000)
                if d is None or not len(d):
                    break
                chunks.append(d.copy())
    a = np.concatenate(chunks, axis=0)
    if len(a) < need:
        a = np.pad(a, ((0, need - len(a)), (0, 0)))
    return a


def analyse(a):
    x = a.astype(np.float64).mean(axis=1)
    x = x[int(1.0 * CAP_RATE):]
    f, p = welch(x, fs=CAP_RATE, window="hann", nperseg=NPER,
                 noverlap=NPER // 2, detrend="constant",
                 scaling="density", return_onesided=True)
    o = {}
    for lo, hi in BANDS:
        o["%d-%d" % (lo, hi)] = 10 * np.log10(
            max(p[(f >= lo) & (f < hi)].sum(), 1e-300))
    o["_rms"] = 10 * np.log10(max((x ** 2).mean(), 1e-300))
    return o


if __name__ == "__main__":
    f = parse_dsf.parse(DSF)
    packed = np.frombuffer(f["payload"], dtype=np.uint8)
    dsd_rate, out_rate = 2822400, 176400
    bpf = dsd_rate // out_rate
    print("DSF DATA : %d bytes (DSD64, 1 kHz tone, mode 0)" % len(packed))
    print("DoP      : DSD64 -> %d Hz, %d bits/frame" % (out_rate, bpf))
    print("iBasso   : device %d | Line-In device %d @ %d\n"
          % (IBASSO, LINE_IN, CAP_RATE))
    for mode in (0, 1):
        pcm = dop_frames(packed, bpf, mode)
        write_wav(os.path.join(WORK, "dop_tone_m%d.wav" % mode), pcm, out_rate)
        print("--- DoP variant %d : %d frames (%.1f s DSD) ---"
              % (mode, len(pcm), len(pcm) * bpf / 8.0 / dsd_rate))
        try:
            a = play_capture(pcm, out_rate)
        except Exception as e:
            print("    FAILED: %s" % str(e)[:110]); continue
        np.save(os.path.join(WORK, "dop_tone_m%d.npy" % mode), a)
        m = analyse(a)
        tone = m["900-1100"]
        print("    rms=%.2f dBFS   tone(900-1100)=%.2f" % (m["_rms"], tone))
        for k, v in m.items():
            if not k.startswith("_"):
                print("      %-11s %8.2f  (rel tone %+7.2f)" % (k, v, v - tone))
        snr = tone - m["2000-20000"]
        print("    tone above 2-20k floor by %+.1f dB => %s\n"
              % (snr, "FRAMING OK" if snr > 20 else "framing likely WRONG"))
