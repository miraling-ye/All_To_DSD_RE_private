# -*- coding: utf-8 -*-
"""Shaper sweep: does the real spectrum MOVE when the shaper changes?

This is the strongest available test short of a runtime trace, because the
three shapers are no longer three similar coefficient sets.  They are three
different NTF orders, statically closed from the firmware:

    shaper 2 -> 8... no:  order 4, zero pair ~12.00 kHz @ DSD64
    shaper 1 ->  order 6, zero pair ~21.08 kHz @ DSD64
    shaper 0 ->  order 8, zero pair ~25.42 kHz @ DSD64

If the device really runs this code, changing
`persist.sys.dsd.shaper.coeffs` must move spectral structure.  The absolute
internal rate is still unknown, so the test is deliberately about MOVEMENT and
its DIRECTION, not about absolute frequencies.

Discipline
----------
* one fresh playback instance per shaper: `dispatch stop` first, so the HAL
  re-runs start_service_action and re-reads the property.  Setting the
  property while an already-initialised converter keeps running would test
  nothing.
* the same silence track, same volume, same 192 kHz line-in, same record gain.
* no adb call inside the capture window.
"""
import os
import re
import subprocess
import sys
import time

import numpy as np
import sounddevice as sd

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
from b1_confirm import metrics, RATE, CH, IN_IDX          # noqa: E402

ADB = r"C:\Android\Sdk\platform-tools\adb.exe"
TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
SHAPERS = [2, 1, 0]
SILENCE_ROW_Y = 884
SECS = 25.0
EXPECT_ZERO = {2: 12.00, 1: 21.08, 0: 25.42}      # kHz @ DSD64, static model


def sh(*a):
    r = subprocess.run([ADB] + list(a), capture_output=True,
                       encoding="utf-8", errors="replace")
    return (r.stdout or "").strip()


def session():
    out = sh("shell", "dumpsys", "media_session")
    st = re.search(r"PlaybackState \{state=(\d+)", out)
    ps = re.search(r"position=(\d+)", out)
    ds = re.search(r"description=([^,]*)", out)
    return (st.group(1) if st else "?",
            int(ps.group(1)) if ps else -1,
            (ds.group(1).strip() if ds else "?"))


def preflight():
    usb = sh("shell", "getprop", "sys.usb.config")
    dsd = sh("shell", "getprop", "persist.sys.all.to.dsd")
    if "uac2" in usb:
        raise SystemExit("ABORT: sys.usb.config=%s -> UAC2 gate active" % usb)
    if dsd != "1":
        raise SystemExit("ABORT: All-To-DSD is %s, this sweep needs it ON" % dsd)
    print("preflight: sys.usb.config='%s' (gate inactive), "
          "persist.sys.all.to.dsd='%s'" % (usb, dsd))
    print("           STREAM_MUSIC volume must not change during the sweep")


def set_shaper(n):
    sh("shell", "setprop", "persist.sys.dsd.shaper.coeffs", str(n))
    got = sh("shell", "getprop", "persist.sys.dsd.shaper.coeffs")
    if got != str(n):
        raise SystemExit("ABORT: shaper property did not take (%s)" % got)
    order = {"2": "order 4", "1": "order 6", "0": "order 8"}.get(got, "?")
    print("  set persist.sys.dsd.shaper.coeffs = %s  (%s, NTF zero pair "
          "%.2f kHz @ DSD64)" % (got, order, EXPECT_ZERO.get(n, float("nan"))))
    return got


def start_fresh_playback():
    """Kill the running converter, then start a new playback instance.

    The new instance is what re-reads the shaper property; a setprop on a
    live converter would change nothing.
    """
    sh("shell", "cmd", "media_session", "dispatch", "stop")
    time.sleep(2.0)
    sh("shell", "input", "tap", "300", str(SILENCE_ROW_Y))
    time.sleep(1.5)
    sh("shell", "cmd", "media_session", "dispatch", "play")
    deadline = time.time() + 30
    ok = False
    while time.time() < deadline:
        st, pos, ds = session()
        if "silence" in ds.lower():
            if st == "2" and pos > 800:
                ok = True
                break
            if st != "2":
                sh("shell", "cmd", "media_session", "dispatch", "play")
        time.sleep(1.0)
    st, pos, ds = session()
    print("    playback: state=%s pos=%d track=%s%s"
          % (st, pos, ds, "" if ok else "   <-- NOT READY"))
    return ok


def record(path, secs=SECS):
    need = int(RATE * secs)
    ws = sd.WasapiSettings(exclusive=True, auto_convert=False)
    rec = sd.InputStream(device=IN_IDX, samplerate=RATE, channels=CH,
                         dtype="float32", extra_settings=ws)
    chunks = []
    t0 = time.time()
    with rec:
        rec.start()
        pos = 0
        while pos < need:
            n = min(32768, need - pos)
            b, of = rec.read(n)
            if of:
                rec.abort()
                raise SystemExit("  OVERRUN")
            chunks.append(b.copy())
            pos += n
    arr = np.concatenate(chunks, axis=0)
    np.save(path, arr)
    return arr, time.time() - t0


def main():
    # argv: any of 2/1/0 to choose the sweep order, then an optional filename
    # suffix.  A repeat run with a suffix is the reproducibility control: the
    # first capture of a sweep ran at 0.48x wall clock while later ones ran at
    # 0.99x, so "first in the sweep" has to be ruled out as the cause of any
    # difference before the difference is attributed to the shaper.
    args = [a for a in sys.argv[1:] if a in ("0", "1", "2")]
    shapers = [int(a) for a in args] if args else SHAPERS
    suffix = sys.argv[-1] if (sys.argv[1:] and sys.argv[-1] not in
                             ("0", "1", "2")) else ""
    preflight()
    results = []
    for n in shapers:
        print("\n" + "=" * 78)
        print("shaper %d" % n)
        print("=" * 78)
        set_shaper(n)
        if not start_fresh_playback():
            print("  playback never became ready; skipping this shaper")
            continue
        out = os.path.join(TMP, "b2_sh%d_silence.npy" % n)
        arr, wall = record(out)
        m = metrics(out)
        print("    captured %.1f s audio in %.1f s wall (%.2fx)"
              % (arr.shape[0] / RATE, wall, SECS / wall))
        print("    peak %7.2f  rms %7.2f  clip %.4f%%  tone margin %.1f dB"
              % (m["peak_db"], m["rms_db"], m["clip_rate"] * 100,
                 m["tone_margin"]))
        results.append((n, out, m))
        sh("shell", "cmd", "media_session", "dispatch", "stop")
        time.sleep(1.0)

    set_shaper(2)          # leave the device on the factory default
    print("\n" + "=" * 78)
    print("captured %d/%d shapers" % (len(results), len(SHAPERS)))
    for n, p, m in results:
        print("  shaper %d -> %s  rms %.2f dBFS  peak %.2f dBFS"
              % (n, os.path.basename(p), m["rms_db"], m["peak_db"]))
    print("property restored to 2 (factory default)")


if __name__ == "__main__":
    main()