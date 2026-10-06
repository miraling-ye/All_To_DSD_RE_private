"""Analog-domain A/B: device All-To-DSD ON vs OFF, Line-In 192 kHz exclusive.

Why analog and not digital: the device never emits a DSF file and USB DAC mode
forces All-To-DSD off (RE doc sec.90.2), so the only observable is the analog
output.  Judgement is therefore spectral/structural, never byte-exact.

Gates (all must hold, else we do not get a usable capture):
  * persist.sys.all.to.dsd must equal the requested state
  * level must be 0 (DSD64, the default real path) unless --level given
  * a FRESH track start (prev/next re-select) so the FiiO service re-runs its
    config path -- pause->play resumes without reconfig and would not re-read
    the level property
  * the logcat must show a fresh PCMTODSD/ALLTO32BIT config block
"""
import os
import re
import subprocess
import sys
import time

import numpy as np
import sounddevice as sd
from scipy.signal import welch

ADB = r"C:\Android\Sdk\platform-tools\adb.exe"
SER = "?"
IN_IDX = 28
RATE = 192000
CH = 2
TRACK = "1k_6dBFS"
CAP_SECS = 12.0
SETTLE = 3.0
OUT = r"H:\ALL_TO_DSD\analog"
BANDS = [(100, 900), (1000, 1100), (2000, 20000), (10000, 20000),
         (20000, 40000), (40000, 80000), (80000, 96000)]
NPER = 262144

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def sh(*a, timeout=30):
    r = subprocess.run([ADB, "-s", SER] + list(a), capture_output=True,
                       encoding="utf-8", errors="replace", timeout=timeout)
    return (r.stdout or "") + (r.stderr or "")


def session():
    out = sh("shell", "dumpsys", "media_session")
    st = re.search(r"PlaybackState \{state=(\d+)", out)
    ps = re.search(r"position=(\d+)", out)
    ds = re.search(r"description=([^,\n]*)", out)
    return (st.group(1) if st else "?",
            int(ps.group(1)) // 1000 if ps else -1,
            ds.group(1).strip() if ds else "?")


def wait_playing(deadline=30.0):
    t0 = time.time()
    last = 0.0
    while time.time() - t0 < deadline:
        st, pos, ds = session()
        if TRACK.lower() in ds.lower() and st == "3" and 0 <= pos < 8:
            return True, "%s pos=%ds" % (ds, pos)
        if time.time() - last > 2.0:
            sh("shell", "cmd", "media_session", "dispatch", "play")
            last = time.time()
        time.sleep(0.5)
    return False, str(session())


def restart_track():
    found = False
    for cmd in ("next", "previous"):
        last = None
        for _ in range(8):
            sh("shell", "cmd", "media_session", "dispatch", cmd)
            time.sleep(1.2)
            st, pos, ds = session()
            if TRACK.lower() in ds.lower():
                found = True
                break
            if ds == last:
                break
            last = ds
        if found:
            break
    if not found:
        return False, "cannot select %s (%s)" % (TRACK, session())
    for _ in range(3):
        st, pos, ds = session()
        if TRACK.lower() in ds.lower() and pos < 8:
            break
        sh("shell", "cmd", "media_session", "dispatch", "previous")
        time.sleep(1.5)
    sh("shell", "cmd", "media_session", "dispatch", "play")
    return wait_playing()


def capture(secs):
    need = int(RATE * secs)
    ws = sd.WasapiSettings(exclusive=True, auto_convert=False)
    rec = sd.InputStream(device=IN_IDX, samplerate=RATE, channels=CH,
                         dtype="float32", extra_settings=ws)
    chunks = []
    with rec:
        rec.start()
        got = 0
        while got < need:
            d, _ = rec.read(min(48000, need - got))
            chunks.append(d.copy())
            got += d.shape[0]
    return np.concatenate(chunks, axis=0)


def analyse(a):
    x = a.astype(np.float64).mean(axis=1)
    x = x[int(0.5 * RATE):]
    f, p = welch(x, fs=RATE, window="hann", nperseg=NPER,
                 noverlap=NPER // 2, detrend="constant",
                 scaling="density", return_onesided=True)
    out = {}
    for lo, hi in BANDS:
        m = (f >= lo) & (f < hi)
        out["%d-%dk" % (lo // 1000 if lo >= 1000 else 0, hi // 1000)] = \
            10 * np.log10(max(p[m].sum(), 1e-300))
    mt = (f >= 940) & (f < 1060)
    out["tone"] = 10 * np.log10(max(p[mt].sum(), 1e-300))
    out["_rms"] = 10 * np.log10(max((x ** 2).mean(), 1e-300))
    return out


def run(state, level, tag):
    sh("shell", "cmd", "media_session", "dispatch", "pause")
    time.sleep(1.0)
    sh("shell", "setprop", "persist.sys.pcm2dsd.level", str(level))
    sh("shell", "setprop", "persist.sys.all.to.dsd", "1" if state == "on" else "0")
    time.sleep(1.0)
    got = sh("shell", "getprop", "persist.sys.all.to.dsd").strip()
    if got != ("1" if state == "on" else "0"):
        raise SystemExit("ABORT: prop=%s want %s" % (got, state))
    sh("shell", "logcat", "-c")
    ok, info = restart_track()
    if not ok:
        raise SystemExit("ABORT %s: %s" % (tag, info))
    time.sleep(SETTLE)
    a = capture(CAP_SECS)
    sh("shell", "cmd", "media_session", "dispatch", "pause")
    log = sh("shell", "logcat", "-d", "-v", "time")
    ev = [l for l in log.splitlines()
          if re.search(r"mode (PCMTODSD|ALLTO32BIT)|p2d is enable|p2d=0|convert_size", l)]
    os.makedirs(OUT, exist_ok=True)
    np.save(os.path.join(OUT, "cap_%s.npy" % tag), a)
    open(os.path.join(OUT, "log_%s.txt" % tag), "w", encoding="utf-8",
         errors="replace").write("\n".join(ev[-25:]))
    m = analyse(a)
    fresh = any("start_config_params" in l or "start_service_action" in l for l in ev)
    p2d = any("PCMTODSD" in l for l in ev)
    m["_fresh"] = fresh
    m["_p2d"] = p2d
    return m


if __name__ == "__main__":
    level = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    res = {}
    for state in ("off", "on"):
        m = run(state, level, "%s_l%d" % (state, level))
        res[state] = m
        print("%-4s l%d  rms=%.2f dBFS  tone=%7.2f  fresh=%s p2d=%s"
              % (state.upper(), level, m["_rms"], m["tone"], m["_fresh"], m["_p2d"]))
        for k, v in m.items():
            if not k.startswith("_"):
                print("        %-10s %8.2f" % (k, v))
    print("\n=== ON vs OFF (analog, 192 kHz Line-In, level %d) ===" % level)
    print("%-10s %9s %9s %8s" % ("band", "OFF", "ON", "delta"))
    for k in res["on"]:
        if k.startswith("_"):
            continue
        print("%-10s %9.2f %9.2f %+8.2f"
              % (k, res["off"][k], res["on"][k], res["on"][k] - res["off"][k]))
    g = res["on"]["tone"] - res["off"]["tone"]
    print("\ntone gain ON-OFF = %+.2f dB   (device 0.5 vs SW-tool 0.5 => expect ~0 dB)"
          % (res["on"]["tone"] - res["off"]["tone"]))
    print("NOTE: OFF path is plain 32-bit PCM passthrough at 192 kHz, so the tone")
    print("      bin is not expected to be at the same frequency/level; treat")
    print("      band SHAPE differences, not absolute levels, as the signal.")
