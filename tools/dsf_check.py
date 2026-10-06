"""DSF layer verification.

A. container structural equality  -- field by field, differences shown
B. payload byte equality         -- length exact, sha256, first mismatch

The payload is checked against the CHANNEL-PLANAR layout derived from the
firmware-facing [A][B] byte-interleaved packed stream:

    mono    : payload = pad4096(ref)
    stereo  : A = ref[0::2], B = ref[1::2]
              payload = pad4096(A) + pad4096(B)

sample_count is per channel = 8 * len(A).

Reference chain is computed from the exact pcm the C++ fed to runStages
(dumped via --jm21-dump-pcm), so gain / resampling / channel selection inside
the tool cannot hide a mismatch.
"""
import hashlib
import os
import struct
import subprocess
import sys
import wave

import numpy as np

import os
import sys

sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import parse_dsf
import refchain as R

EXE = r"H:\ALL_TO_DSD\build\flac2dsf.exe"
T = os.environ.get("DSF_TEST_DIR", r"C:\Users\18785\AppData\Local\Temp\opencode\dsf")
BLOCK = 4096


def pad_block(b):
    n = len(b) + (-len(b)) % BLOCK
    return bytes(b) + b"\x00" * (n - len(b))


def planar_payload(ref, ch):
    """Expected DATA payload for the channel-planar DSF layout."""
    if ch <= 1:
        return pad_block(ref)
    A = bytes(ref[0::2])
    B = bytes(ref[1::2])
    return pad_block(A) + pad_block(B)


def samples_per_channel(ref, ch):
    return 8 * (len(ref) // ch if ch > 1 else len(ref))


def make_wav(path, n, ch, seed=0):
    with wave.open(path, "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(44100)
        rows = np.zeros((n, ch), dtype="<i2")
        for i in range(n):
            for c in range(ch):
                v = ((i * 7919 + c * 104729 + seed * 31337) % 65536) - 32768
                rows[i, c] = np.clip(v, -32768, 32767)
        w.writeframes(rows.tobytes())
    return path


def read_pcm(path):
    return [struct.unpack("<d", struct.pack("<Q", int(x, 16)))[0]
            for x in open(path).read().split()]


def convert(label, n, ch, mode=0, seed=0, extra=()):
    wav = os.path.join(T, "%s.wav" % label)
    dsf = os.path.join(T, "%s.dsf" % label)
    p0 = os.path.join(T, "%s_pcm0.txt" % label)
    make_wav(wav, n, ch, seed)
    r = subprocess.run([EXE, wav, dsf, "--jm21", "--jm21-mode", str(mode),
                        "--rate", "64", "--no-tags",
                        "--jm21-dump-pcm", p0] + list(extra),
                       capture_output=True, text=True)
    if r.returncode or not os.path.exists(dsf):
        print("  convert failed: %s" % (r.stderr or r.stdout)[:200])
        return None
    f = parse_dsf.parse(dsf)
    payload = f.pop("payload")
    return dict(dsf=f, payload=payload, pcm0=read_pcm(p0),
                pcm1=read_pcm(p0 + ".ch1") if ch > 1 else None,
                frames=n, ch=ch, mode=mode, path=dsf)


def verify(path, ref, ch):
    """(container_ok, payload_ok, detail).  ref is the [A][B] packed stream."""
    try:
        f = parse_dsf.parse(path)
    except Exception as e:
        return False, False, {"error": str(e)}
    payload = f.pop("payload")
    det = {}
    expect = planar_payload(ref, ch)
    spc = samples_per_channel(ref, ch)
    # --- container ---
    cbad = []
    if f["channel_num"] != ch:
        cbad.append("channel_num=%d want %d" % (f["channel_num"], ch))
    if f["bits_per_sample"] != 1:
        cbad.append("bits_per_sample")
    if f["block_size_per_channel"] != BLOCK:
        cbad.append("block_size_per_channel")
    if f["data_offset"] != 80:
        cbad.append("data_offset=%d" % f["data_offset"])
    if f["fmt_chunk_size"] != 52:
        cbad.append("fmt_chunk_size")
    if f["dsd_chunk_size"] != 28:
        cbad.append("dsd_chunk_size")
    if f["dsd_total_size"] != f["file_size"]:
        cbad.append("dsd_total_size!=file_size")
    if f["data_chunk_size"] != len(payload) + 12:
        cbad.append("data_chunk_size!=payload+12")
    if len(payload) % BLOCK:
        cbad.append("payload not whole blocks")
    if f["sample_count"] != spc:
        cbad.append("sample_count=%d want %d" % (f["sample_count"], spc))
    det["container_bad"] = cbad
    # --- payload ---
    pbad = []
    n = min(len(payload), len(expect))
    first = next((i for i in range(n) if payload[i] != expect[i]), None)
    mism = sum(1 for i in range(n) if payload[i] != expect[i])
    if len(payload) != len(expect):
        pbad.append("payload len %d want %d" % (len(payload), len(expect)))
    if first is not None:
        pbad.append("byte %d differs" % first)
    if mism:
        pbad.append("%d mismatches" % mism)
    sha_eq = (len(payload) == len(expect) and
              hashlib.sha256(payload).hexdigest() == hashlib.sha256(expect).hexdigest())
    det.update(payload_len=len(payload), expect_len=len(expect),
               first_mismatch=first, mismatches=mism, sha_equal=sha_eq)
    det["payload_bad"] = pbad
    return not cbad, not pbad, det


def show(label, res, ref):
    f = res["dsf"]
    cok, pok, det = verify(res["path"], ref, res["ch"])
    print("\n===== %s =====" % label)
    print("  A. container structural equality")
    for k in ("channel_num", "bits_per_sample", "block_size_per_channel",
              "sampling_frequency", "sample_count", "data_offset",
              "fmt_chunk_size", "dsd_chunk_size", "file_size",
              "data_payload_size", "data_blocks", "data_payload_tail"):
        print("     %-24s %s" % (k, f.get(k)))
    if det.get("container_bad"):
        print("     container problems: %s" % det["container_bad"])
    print("  B. payload byte equality (channel-planar from [A][B] ref)")
    print("     reference packed bytes      : %d" % len(ref))
    print("     payload bytes               : %d  (expect %d)"
          % (det["payload_len"], det["expect_len"]))
    print("     payload == expected         : %s" % pok)
    print("     total mismatches            : %d" % det["mismatches"])
    print("     first mismatch              : %s" % (det["first_mismatch"] if det["first_mismatch"] is not None else "-"))
    print("     sha256 identical            : %s" % det["sha_equal"])
    print("  VERDICT: %s" % ("PASS" if (cok and pok) else "*** FAIL ***"))
    return cok and pok


if __name__ == "__main__":
    os.makedirs(T, exist_ok=True)
    allok = True
    for ch, name in ((1, "mono"), (2, "stereo")):
        res = convert(name + "_short", 256, ch, 0)
        if not res:
            allok = False
            continue
        ref = R.reference_packed(res["pcm0"], res["pcm1"], 0)
        allok &= show("%s, 256 frames, mode 0" % name, res, ref)
    print()
    print("DSF LAYER: %s" % ("PASS" if allok else "*** FAIL ***"))
    sys.exit(0 if allok else 1)