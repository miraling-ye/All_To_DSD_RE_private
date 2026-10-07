"""GATE 5c: multi-block --jm21 regression.

Why this exists (RE doc sec.114): `--jm21` used to force `planarBlocks`,
which reorders the 4096-byte data blocks.  The 128-frame golden vectors
produce exactly ONE block per channel, so `transposeData()` was the identity
and the bug was invisible -- every gate stayed green while real music played
at the wrong pitch with noise.  Only long audio (thousands of blocks per
channel) exposes it.

What this pins down: the data area must be all channel-A blocks followed by
all channel-B blocks, with no interleaving and no reordering.
"""
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
import parse_dsf
import refchain as R

EXE = r"H:\ALL_TO_DSD\build\flac2dsf.exe"
WORK = r"H:\ALL_TO_DSD\gate5"
BLOCK = 4096
SECONDS = 20
RATE = 88200


def pad4096(b):
    b = bytes(b)
    n = len(b) + (-len(b)) % BLOCK
    return b + b"\x00" * (n - len(b))


def build_input(path):
    """20 s of asymmetric pseudo-random int32 stereo at 88200 Hz."""
    rng = np.random.default_rng(20261007)
    n = RATE * SECONDS
    L = rng.integers(-(2 ** 30), 2 ** 30, n).astype(np.int32)
    Rr = (rng.integers(-(2 ** 29), 2 ** 29, n) ^ 0x5A5A5A5A).astype(np.int32)
    inter = np.empty(n * 2, dtype=np.int32)
    inter[0::2] = L
    inter[1::2] = Rr
    with open(path, "wb") as f:
        f.write(inter.tobytes())


def main():
    os.makedirs(WORK, exist_ok=True)
    raw = os.path.join(WORK, "mb_in.pcm")
    dsf = os.path.join(WORK, "mb.dsf")
    want = RATE * SECONDS * 8
    if (not os.path.exists(raw)) or os.path.getsize(raw) < want * 0.9:
        build_input(raw)
    print("GATE 5c  input %.0f s @ %d Hz, %d B" % (SECONDS, RATE, os.path.getsize(raw)))

    if os.path.exists(dsf):
        os.remove(dsf)
    r = subprocess.run([EXE, "--jm21", "--jm21-mode", "0", "--arg6", "0",
                        "--gain", "0dB", "-d", "0", "--stream", raw,
                        "--pcm-bits", "32", "--pcm-channels", "2",
                        "--pcm-rate", str(RATE), dsf],
                       capture_output=True, text=True)
    if r.returncode != 0 or not os.path.exists(dsf):
        print("GATE 5c  conversion failed rc=%d %s"
              % (r.returncode, (r.stderr or r.stdout or "")[:90]))
        return 1

    f = parse_dsf.parse(dsf)
    pay = f["payload"]
    per_ch = f["data_blocks"] // 2
    print("        blocks=%d  (%d per channel -- multi-block is the point)"
          % (f["data_blocks"], per_ch))
    if per_ch < 16:
        print("GATE 5c  too few blocks to exercise ordering              : FAIL")
        return 1

    _A01, _B01, P = R.reference_real32(open(raw, "rb").read(), mode=0, d8=16.0)
    Ar, Br = R.deinterleave_AB(P, len(P) // 2)
    expA, expB = pad4096(Ar), pad4096(Br)
    half = len(pay) // 2
    gotA, gotB = pay[:half], pay[half:]
    aok = gotA == expA
    bok = gotB == expB
    print("        channel-A block order  : %s" % ("OK" if aok else "MISMATCH"))
    print("        channel-B block order  : %s" % ("OK" if bok else "MISMATCH"))
    ok = aok and bok and len(gotA) == len(expA) and len(gotB) == len(expB)
    print("GATE 5c  multi-block block layout              : %s"
          % ("PASS" if ok else "FAIL"))
    if not ok:
        print("         Block-layout regression: the data area must be all")
        print("         channel-A blocks then all channel-B blocks.")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
