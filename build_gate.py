# -*- coding: utf-8 -*-
"""C++ production build gate for the JM21 reference implementation.

Discipline (established after the "stale exe gave a false pass" incident):

    1. delete old exes
    2. build
    3. build failure -> STOP, do not continue
    4. never reuse an old exe
    5. only continue after confirming both exes exist with fresh
       mtime and a recorded sha256

Plus a source scan (GATE 1) that rejects the two regressions which can
otherwise pass by luck on some inputs:
    * `d8 = 16 - mode`      (synthetic-harness artefact; real d8 = 16 - arg6,
                              and arg6 == 0 on the real w3=32 path)
    * `std::fma` / `fma(`   (not correctly rounded)

Usage:
    python build_gate.py            # scan + delete + build + verify
    python build_gate.py --scan-only
"""
import hashlib
import os
import re
import subprocess
import sys
import time

ROOT = r"H:\ALL_TO_DSD"
SRC = os.path.join(ROOT, "src")
BUILD = os.path.join(ROOT, "build")
EXES = ("flac2dsf.exe", "flac2wav.exe")
GOLDEN = os.path.join(ROOT, "golden", "real32")

BAD = [
    (r"d8\s*=\s*16\s*-\s*mode", "d8 = 16 - mode (must be 16 - arg6, arg6==0)"),
    (r"16\s*-\s*(o\.)?jm21Mode", "d8 coupled to mode"),
    (r"std::fma", "std::fma is not correctly rounded"),
    (r"\bfma\s*\(", "fma() builtin is not correctly rounded"),
]

OK, FAIL = "PASS", "FAIL"


def sha(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def gate1_source_scan():
    bad = 0
    for f in sorted(os.listdir(SRC)):
        if not f.endswith((".cpp", ".h")):
            continue
        p = os.path.join(SRC, f)
        src = open(p, encoding="utf-8", errors="replace").read()
        code = re.sub(r"//[^\n]*", "", src)
        code = re.sub(r"/\*.*?\*/", "", code, flags=re.S)
        for pat, why in BAD:
            for m in re.finditer(pat, code):
                ln = code[:m.start()].count("\n") + 1
                print("  VIOLATION %s:%d  %r  [%s]" % (p, ln, m.group(0), why))
                bad += 1
    print("GATE 1  source scan (d8 / std::fma)      : %s%s"
          % (OK if not bad else FAIL, "" if not bad else "  (%d)" % bad))
    return bad == 0


def gate2_delete():
    os.makedirs(BUILD, exist_ok=True)
    removed = []
    for e in EXES:
        p = os.path.join(BUILD, e)
        if os.path.exists(p):
            os.remove(p)
            removed.append(e)
    for e in EXES:
        assert not os.path.exists(os.path.join(BUILD, e)), "failed to delete " + e
    print("GATE 2a delete old exes                  : %s  (removed: %s)"
          % (OK, ", ".join(removed) if removed else "none present"))
    return True


def gate2_build():
    r = subprocess.run(["cmd", "/c", "build.bat"], cwd=ROOT,
                       capture_output=True, text=True)
    out = (r.stdout or "") + (r.stderr or "")
    print("GATE 2b build.bat exit code              : %s (rc=%d)"
          % (OK if r.returncode == 0 else FAIL, r.returncode))
    if r.returncode != 0:
        print("---- build output ----")
        print(out.strip()[:4000])
        print("----------------------")
        return False
    return True


def gate3_verify():
    ok = True
    for e in EXES:
        p = os.path.join(BUILD, e)
        if not os.path.exists(p):
            print("GATE 3  %-16s missing              : %s" % (e, FAIL))
            ok = False
            continue
        b = os.path.getsize(p)
        mt = time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(os.path.getmtime(p)))
        print("GATE 3  %-16s %9d B  %s  %s" % (e, b, mt, sha(p)[:32]))
    return ok


def gate2c_no_bitrev():
    """The DSF payload must NOT be bit-reversed.

    2026-10-07: a bit-reverse "fix" was added here on a misdiagnosis and made
    every DSF file the user played back sound noisy.  The device's own DSD
    wire order is already what the DSF data area wants; reversing the bytes
    folds the shaped noise back into the audible band.  Keep this guard so
    the experiment is not repeated.
    """
    p = os.path.join(SRC, "dsf.cpp")
    src = open(p, encoding="utf-8", errors="replace").read()
    body = src.split("void DsfWriter::writeBlock")[1].split("void DsfWriter::")[0]           if "void DsfWriter::writeBlock" in src else ""
    has_rev = ("bitrev" in body) or ("0x80 >> k" in body)
    print("GATE 2c DSF payload NOT bit-reversed      : %s" % (OK if not has_rev else FAIL))
    return not has_rev


def golden_inventory():
    if not os.path.isdir(GOLDEN):
        print("GATE 4  golden baseline missing          : %s" % FAIL)
        return False
    metas = sorted(f for f in os.listdir(GOLDEN) if f.endswith(".meta"))
    modes = sorted({m.split("_m")[1].split("_")[0] for m in metas})
    print("GATE 4  golden/real32 baseline            : %s  (%d cases, modes %s)"
          % (OK if metas else FAIL, len(metas), ",".join(modes)))
    return bool(metas)


if __name__ == "__main__":
    scan_only = "--scan-only" in sys.argv
    results = [("1", gate1_source_scan())]
    if not scan_only:
        results.append(("2a", gate2_delete()))
        if results[-1][1]:
            results.append(("2b", gate2_build()))
            if results[-1][1]:
                results.append(("3", gate3_verify()))
        results.append(("2c", gate2c_no_bitrev()))
        results.append(("4", golden_inventory()))
    # GATE 5b: FIR (default) path byte-exact regression
    g5b = subprocess.run([sys.executable, os.path.join(ROOT, "gate5_fir.py")],
                          capture_output=True, text=True)
    tail = [l for l in g5b.stdout.splitlines() if "GATE 5b" in l]
    print(tail[-1] if tail else "GATE 5b  FIR path regression           : " + FAIL)
    results.append(("5b", g5b.returncode == 0 and bool(tail) and "PASS" in tail[-1]))

    print()
    failed = [g for g, ok in results if not ok]
    if failed:
        print("BUILD GATE: %s  (failed gates: %s)  -> STOP, do not use any exe"
              % (FAIL, ", ".join(failed)))
        sys.exit(1)
    print("BUILD GATE: %s  -> may proceed to GATE 5 (--jm21 golden regression)"
          % OK)
