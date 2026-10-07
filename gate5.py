# -*- coding: utf-8 -*-
"""GATE 5: C++ production exe vs golden/real32 (firmware) vs Python reference.

Three-way byte comparison for BOTH real modes (0 and 2):
    C++ exe (--jm21 --jm21-mode M)  ==  Python exact-FMA reference  ==  firmware golden

Risk being tested (flagged in handover): the C++ --jm21 path contains a
resampler.  It must degenerate to IDENTITY for an 88200 Hz input, otherwise
it would apply filtering the firmware golden never had.
"""
import hashlib
import os
import struct
import subprocess
import sys
import wave

sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
import refchain as R
import parse_dsf

ROOT = r"H:\ALL_TO_DSD"
EXE = os.path.join(ROOT, "build", "flac2dsf.exe")
GOLD = os.path.join(ROOT, "golden", "real32")
WORK = os.path.join(ROOT, "gate5")
CASES = ("asym", "impL", "impR", "alt", "full", "small")
MODES = (0, 2)
RATE = 88200            # device level-0/1 PCM rate
BLOCK = 4096


def sha(b):
    return hashlib.sha256(b).hexdigest()


def pad4096(b):
    n = len(b) + (-len(b)) % BLOCK
    return bytes(b) + b"\x00" * (n - len(b))


def write_wav_int32(path, raw_i32, rate=RATE):
    """raw_i32 is the exact firmware input byte stream (int32 stereo)."""
    n = len(raw_i32) // 4
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(4)
        w.setframerate(rate)
        w.writeframes(raw_i32[:n * 4])


def dsf_payload(path):
    f = parse_dsf.parse(path)
    return f["payload"], f


def main():
    os.makedirs(WORK, exist_ok=True)
    allok = True
    print("%-7s %-4s %-11s %8s %8s %6s %6s  %s" %
          ("case", "mode", "layer", "len_cpp", "len_ref", "mism", "first", "sha match"))
    print("-" * 78)
    for case in CASES:
        for mode in MODES:
            base = os.path.join(GOLD, "%s_m%d_a0" % (case, mode))
            raw = open(base + "_input.int32", "rb").read()
            P_fw = open(base + "_packed_fw.bin", "rb").read()
            A01, B01, P_py = R.reference_real32(raw, mode=mode, d8=16.0)

            wav = os.path.join(WORK, "%s_m%d.wav" % (case, mode))
            dsf = os.path.join(WORK, "%s_m%d.dsf" % (case, mode))
            write_wav_int32(wav, raw)
            # --gain 0dB and -d 0 are REQUIRED for byte-exactness against the
            # firmware: the device applies no digital gain and no dither on this
            # path.  These are exactly the two drifts GATE 5 is meant to catch.
            # -r 64: the jm21 path still produces DSF here (the WAV switch
            # keys off o.L on the FIR path's rate plan), and the firmware golden
            # vectors were captured at DSD64 / 88200 Hz.  This gate measures the
            # CONTENT of the packed stream, not the rate plan.
            # -r 64 + --force-dsf: below 256 the tool emits a WAV (sec.116), so
            # --force-dsf keeps this on the 1-bit DSF path where the firmware
            # golden vectors were captured (88200 Hz / DSD64).
            r = subprocess.run([EXE, "--jm21", "--jm21-mode", str(mode),
                                "-r", "64", "--force-dsf",
                                "--arg6", "0", "--gain", "0dB", "-d", "0",
                                wav, dsf],
                               capture_output=True, text=True)
            if r.returncode != 0 or not os.path.exists(dsf):
                print("%-7s %-4d %-11s BUILD FAILED rc=%d %s"
                      % (case, mode, "-", r.returncode, (r.stderr or "")[:60]))
                allok = False
                continue

            pay, f = dsf_payload(dsf)
            A_ref, B_ref = R.deinterleave_AB(P_fw, len(P_fw) // 2)
            # The device's own DSF exports store the [A][B] byte-interleaved
            # wire stream VERBATIM (verified against a device-generated file,
            # sec.101).  Expected payload = interleave(pad(A), pad(B)).
            # Per-channel 4096-byte blocks, A block then B block.  NOTE: with
            # only one block per channel this equals the frame-interleaved
            # form, so it cannot detect a broken transposeData() -- hence the
            # multi-block case below (sec.114).
            exp_cpp = pad4096(A_ref) + pad4096(B_ref)

            for layer, got, want in (("A/B", (A01, B01), None),
                                     ("packed", P_py, P_fw),
                                     ("cpp-payload", pay, exp_cpp)):
                if want is None:
                    ok = True
                    print("%-7s %-4d %-11s %8d %8d %6s %6s  %s"
                          % (case, mode, "A/B", len(A01), len(B01), "-", "-",
                             "both %d B (ref)" % len(A01)))
                    continue
                n = min(len(got), len(want))
                mism = [i for i in range(n) if got[i] != want[i]]
                ok = (len(got) == len(want)) and not mism
                allok = allok and ok
                print("%-7s %-4d %-11s %8d %8d %6d %6s  %s"
                      % (case, mode, layer, len(got), len(want), len(mism),
                         mism[0] if mism else "-",
                         "OK" if ok else "FAIL  cpp=%s want=%s"
                         % (sha(got)[:10], sha(want)[:10])))
    print()
    print("GATE 5 (C++ vs Python vs firmware, modes 0+2):", "PASS" if allok else "FAIL")
    return 0 if allok else 1


if __name__ == "__main__":
    sys.exit(main())
