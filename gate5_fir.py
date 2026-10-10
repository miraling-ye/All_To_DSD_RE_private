"""GATE 5b: FIR (default) path regression against a golden baseline.

Why this exists (REVERSE_ENGINEERING.md sec.107.5): GATE 5 only exercises
--jm21.  A change that broke the FIR path would have stayed green.  That is
exactly what happened during the gain/dither investigation — the FIR output
went audibly wrong while every existing gate stayed PASS.

The baseline is byte hashes of files produced by the build that the user
verified clean on the JM21 (default -3 dB gain + 0.05 TPDF dither, the
parameters that path requires — see sec.107.3).  Both DSD rates are covered
because the rate plan differs between them.
"""
import hashlib
import json
import os
import subprocess
import sys
import wave

sys.path.insert(0, r"H:\ALL_TO_DSD\tools")

EXE = r"H:\ALL_TO_DSD\build\flac2dsf.exe"
GOLD = r"H:\ALL_TO_DSD\golden\fir"
SRC = r"H:\ALL_TO_DSD\golden\real32"
WORK = r"H:\ALL_TO_DSD\gate5"
CASES = ("asym", "impL", "impR", "alt", "full", "small")
RATES = (256, 512)   # >=256 stays on the 1-bit DSF path (sec.116)
OK, FAIL = "PASS", "FAIL"


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def write_wav(path, raw, rate=88200):
    with wave.open(path, "wb") as w:
        w.setnchannels(2); w.setsampwidth(4); w.setframerate(rate)
        w.writeframes(raw)


def main():
    man_path = os.path.join(GOLD, "MANIFEST.json")
    if not os.path.exists(man_path):
        print("GATE 5b  FIR baseline missing            : %s" % FAIL)
        return 1
    man = json.load(open(man_path))
    os.makedirs(WORK, exist_ok=True)

    print("%-8s %-5s %10s %10s %6s  %s" %
          ("case", "-r", "size_now", "size_gold", "match", "verdict"))
    print("-" * 62)
    allok = True
    for case in CASES:
        key_in = "%s_m0_a0_input.int32" % case
        if not os.path.exists(os.path.join(SRC, key_in)):
            print("%-8s source input missing              : %s" % (case, FAIL))
            allok = False
            continue
        raw = open(os.path.join(SRC, key_in), "rb").read()
        for R in RATES:
            key = "%s_r%d" % (case, R)
            if key not in man:
                print("%-8s %-5d baseline entry missing        : %s" % (case, R, FAIL))
                allok = False
                continue
            wav = os.path.join(WORK, "fir_%s.wav" % case)
            out = os.path.join(WORK, "fir_%s_r%d.dsf" % (case, R))
            write_wav(wav, raw)
            # default parameters: -3 dB gain + 0.05 dither (sec.107.3)
            r = subprocess.run([EXE, "-r", str(R), wav, out],
                               capture_output=True, text=True)
            if r.returncode != 0 or not os.path.exists(out):
                print("%-8s %-5d conversion failed rc=%d" % (case, R, r.returncode))
                allok = False
                continue
            got = sha256(out)
            want = man[key]["sha256"]
            good = got == want
            allok = allok and good
            print("%-8s %-5d %10d %10d %6s  %s" %
                  (case, R, os.path.getsize(out), man[key]["size"],
                   "yes" if good else "NO", OK if good else FAIL))
            os.remove(out)
        if os.path.exists(wav):
            os.remove(wav)

    print()
    print("GATE 5b  FIR path byte-exact vs baseline  : %s" % (OK if allok else FAIL))
    if not allok:
        print("         A FIR-path regression: the default FIR path must keep using")
        print("         -3 dB gain + 0.05 dither.  --gain 0dB -d 0 is for --jm21 only.")
    return 0 if allok else 1


if __name__ == "__main__":
    sys.exit(main())
