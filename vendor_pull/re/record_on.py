# -*- coding: utf-8 -*-
"""Record the missing All-To-DSD ON takes in the non-overloaded regime.

Already on disk:
    OFF : off_silence / off_1k_-6dBFS / off_1k_-60dBFS
    ON  : cap_silence / cap_1k(-6dBFS)
Recording now (device is ON):
    ON  : 1 kHz -60 dBFS, 1 kHz -40 dBFS

-60 dBFS is the clean paired comparison: it was measured on both sides and sits
~26 dB above the ADC floor while being ~54 dB below the overload knee seen at
-6 dBFS.
"""
import os
import struct
import sys

import numpy as np
import sounddevice as sd

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
from jm21_analog import OUT_IDX, IN_IDX, RATE  # noqa: E402

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
A1 = os.path.join(TMP, "a1")
FS24 = 8388607.0


def write_wav24(path, x, sr, nch=2):
    v = np.clip(np.rint(np.asarray(x) * FS24), -8388608, 8388607).astype(np.int64)
    data = bytearray()
    for k in range(len(v)):
        for c in range(nch):
            data += struct.pack("<i", int(v[k]))[:3]
    with open(path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt ")
        f.write(struct.pack("<IHHIIHH", 16, 1, nch, sr, sr * nch * 3, nch * 3, 24))
        f.write(b"data" + struct.pack("<I", len(data)) + bytes(data))


def make(db, sr=192000, seconds=12.0):
    n = int(sr * seconds)
    t = np.arange(n) / sr
    x = 10 ** (db / 20.0) * np.sin(2 * np.pi * 1000.0 * t)
    p = os.path.join(A1, "1k_%ddBFS_192000.wav" % db)
    write_wav24(p, x, sr)
    return p


def record(path, seconds=12.0):
    import wave
    d = open(path, "rb").read()
    assert d[:4] == b"RIFF"
    i, fmt = 12, None
    while i < len(d) - 8:
        tag = d[i:i + 4]
        sz = struct.unpack("<I", d[i + 4:i + 8])[0]
        if tag == b"fmt ":
            fmt = struct.unpack("<HHIIHH", d[i + 8:i + 24])
        elif tag == b"data":
            raw = d[i + 8:i + 8 + sz]
            break
        i += 8 + sz + (sz & 1)
    ch, sr = fmt[1], fmt[2]
    n = len(raw) // (3 * ch)
    a = np.zeros(n)
    for k in range(n):
        v = 0
        for c in range(ch):
            o = (k * ch + c) * 3
            w = raw[o] | (raw[o + 1] << 8) | (raw[o + 2] << 16)
            if w & 0x800000:
                w -= 0x1000000
            v += w
        a[k] = v / (2 * ch * 8388608.0)
    need = int(RATE * seconds)
    sig = np.tile(a, int(np.ceil(need / len(a))))[:need]
    st = np.column_stack([sig, sig]).astype(np.float32)
    ws = sd.WasapiSettings(exclusive=True, auto_convert=False)
    rec = sd.InputStream(device=IN_IDX, samplerate=RATE, channels=2,
                         dtype="float32", extra_settings=ws)
    with rec:
        play = sd.OutputStream(device=OUT_IDX, samplerate=sr, channels=2,
                               dtype="float32", extra_settings=ws)
        with play:
            chunks, pos = [], 0
            while pos < need:
                m = min(32768, need - pos)
                play.write(st[pos:pos + m])
                b, of = rec.read(m)
                if of:
                    raise SystemExit("overrun")
                chunks.append(b.copy())
                pos += m
    return np.concatenate(chunks, axis=0)


if __name__ == "__main__":
    for db in (-60, -40):
        src = os.path.join(A1, "1k_-60dBFS_192000.wav") if db == -60 \
            else make(db)
        out = os.path.join(TMP, "on_1k_%ddBFS.npy" % db)
        if os.path.exists(out):
            print("reusing %s" % os.path.basename(out), flush=True)
            continue
        p = src if db == -60 else src
        if db == -40:
            p = make(-40)
        print("recording ON 1 kHz %d dBFS ..." % db, flush=True)
        x = record(p)
        np.save(out, x)
        print("  saved %s  (%d frames)" % (os.path.basename(out), len(x)),
              flush=True)