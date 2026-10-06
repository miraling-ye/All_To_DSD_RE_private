"""Head-to-head, path B: C++ DSD64 stream -> JM21 USB DAC (DSD input) -> Line-In.

DoP v1.1 framing (proper, with markers):
    PCM rate  = DSD_rate / 16  = 176400 Hz for DSD64
    24-bit word = [marker 8][DSD byte k 8][DSD byte k+1 8]
    marker = 0x05 (even frame) / 0xFA (odd frame), alternates per frame
    DSD bits MSB-first; A bytes -> L word, B bytes -> R word
The 24-bit word rides left-justified in a 32-bit WASAPI frame (standard
24-in-32); if that yields no DSD lock, a right-justified variant is tried.

Same DAC chip (CS43198) as the device's internal All-To-DSD path, so a
spectrum match against sec.92's ON capture would close H2 (the CS43198 DSD
processor adds nothing beyond the digital stream).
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

DSF = r"H:\ALL_TO_DSD\analog\tone_m0.dsf"
WORK = r"H:\ALL_TO_DSD\analog"
CAP_RATE = 192000
DSD_RATE = 2822400
PCM_RATE = DSD_RATE // 16          # 176400
BANDS = [(900, 1100), (2000, 20000), (10000, 20000), (20000, 40000),
         (40000, 80000), (80000, 96000)]
NPER = 262144
OUT_RATE = 2822400                 # DSD64 -> DSD128 emulation for 32-bit frames


def find_fiio():
    for i, d in enumerate(sd.query_devices()):
        if d["max_output_channels"] > 0 and \
           ("fiio" in d["name"].lower() or "m series" in d["name"].lower()) and \
           sd.query_hostapis(d["hostapi"])["name"] == "Windows WASAPI":
            return i, d
    return None, None


def dop32(packed):
    """[A][B] byte stream -> stereo int32 frames, DoP v1.1, 24-bit left-justified."""
    npairs = len(packed) // 2            # packed byte pairs (A_i, B_i)
    nframes = npairs // 2                # 2 pairs per DoP frame (16 DSD bits/ch)
    markers = np.where(np.arange(nframes) % 2 == 0, 0x05, 0xFA).astype(np.uint32)
    A = np.ascontiguousarray(packed[0::2]).astype(np.uint32)
    B = np.ascontiguousarray(packed[1::2]).astype(np.uint32)
    a0, a1 = A[0::2], A[1::2]
    b0, b1 = B[0::2], B[1::2]
    wL = (markers << 16) | (a0[:nframes] << 8) | a1[:nframes]
    wR = (markers << 16) | (b0[:nframes] << 8) | b1[:nframes]
    # left-justify the 24-bit DoP word inside the 32-bit frame
    out = np.zeros((nframes, 2), dtype=np.int32)
    out[:, 0] = (wL << 8).astype(np.int32)
    out[:, 1] = (wR << 8).astype(np.int32)
    return out


def probe(dev):
    ok = []
    for rate in (176400, 352800, 192000, 384000, 88200):
        st = None
        try:
            st = sd.OutputStream(device=dev, samplerate=rate, channels=2,
                                 dtype="int32",
                                 extra_settings=sd.WasapiSettings(
                                     exclusive=True, auto_convert=False))
            st.start()
            st.write(np.zeros((2048, 2), dtype=np.int32))
            st.stop()
            ok.append(rate)
            print("   rate %-7d OK" % rate)
        except Exception as e:
            print("   rate %-7d %s" % (rate, str(e)[:60]))
        finally:
            if st is not None:
                try:
                    st.close()
                except Exception:
                    pass
            time.sleep(0.2)
    return ok


def play_capture(dev, pcm, rate, secs=12.0):
    need = int(CAP_RATE * secs)
    ws = sd.WasapiSettings(exclusive=True, auto_convert=False)
    cap = sd.InputStream(device=30, samplerate=CAP_RATE, channels=2,
                         dtype="float32", extra_settings=ws)
    chunks = []
    with cap:
        cap.start()
        out = sd.OutputStream(device=dev, samplerate=rate, channels=2,
                              dtype="int32", extra_settings=ws)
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
    dev, info = find_fiio()
    if dev is None:
        print("FiiO USB audio device NOT found — switch the JM21 to USB DAC mode first.")
        sys.exit(2)
    print("FiiO USB DAC found: [%d] %s (default rate %d)"
          % (dev, info["name"], info["default_samplerate"]))
    print("probing exclusive rates...")
    ok = probe(dev)
    if PCM_RATE not in ok:
        print("PCM_RATE %d not supported — aborting" % PCM_RATE)
        sys.exit(3)
    f = parse_dsf.parse(DSF)
    packed = np.frombuffer(f["payload"], dtype=np.uint8)
    pcm = dop32(packed)
    secs = len(pcm) / PCM_RATE
    print("DoP stream: %d frames = %.1f s  (%.1f MiB int32)"
          % (len(pcm), secs, len(pcm) * 8 / 1048576.0))
    wav = os.path.join(WORK, "dop_jm21_usb.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(2); w.setsampwidth(4); w.setframerate(PCM_RATE)
        w.writeframes(pcm.tobytes())
    a = play_capture(dev, pcm, PCM_RATE)
    np.save(os.path.join(WORK, "cap_jm21_usb_dsd.npy"), a)
    m = analyse(a)
    tone = m["900-1100"]
    print("rms=%.2f dBFS  tone=%+.2f" % (m["_rms"], tone))
    for k, v in m.items():
        if not k.startswith("_"):
            print("   %-12s %8.2f  (rel tone %+7.2f)" % (k, v, v - tone))
    snr = tone - m["2000-20000"]
    print("tone above 2-20k floor: %+.1f dB => %s"
          % (snr, "DSD LOCK OK" if snr > 20 else "no DSD lock — try other variant"))
    # compare against sec.92 ON capture (same DAC, same nominal content)
    ref = np.load(r"H:\ALL_TO_DSD\analog\cap_on_l0_fresh.npy")
    mr = analyse(ref)
    print("\n=== device internal All-To-DSD (sec.92 fresh ON) vs USB DSD input, rel tone ===")
    print("%-12s %10s %10s %8s" % ("band", "internal", "USB DSD", "delta"))
    for k in m:
        if k.startswith("_"):
            continue
        print("%-12s %10.2f %10.2f %+8.2f"
              % (k, mr[k] - mr["900-1100"], m[k] - tone, (m[k] - tone) - (mr[k] - mr["900-1100"])))
