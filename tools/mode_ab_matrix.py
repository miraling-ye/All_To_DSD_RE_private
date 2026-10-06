# -*- coding: utf-8 -*-
"""Mode-selector black-box verification: persist.sys.pcm2dsd.level A/B matrix.

Static chain under test (RE doc §73):
    persist.sys.pcm2dsd.level -> GPC+0x70 -> caller w5 -> w26 = (w5<2)?GPC+0x68:2
    GPC+0x68 == 0 always ->  level<2: mode 0 (8 taps, d8=16)
                             level>=2: mode 2 (4 taps, d8=14)

Predictions:
    P1 pair consistency : rep0 ~= rep1 within each level
    P2 pair equality    : level0 ~= level1, level2 ~= level3  (band shape)
    P3 group difference : {0,1} vs {2,3} differ in 10-20k / 20-40k shape
    P4 tone gain        : group(2,3) tone power - group(0,1) ~= 20*log10(14/16)
                          = -1.16 dB  (d8 is the only gain change)

Every run: stop -> setprop level -> play -> verify session (state=2 + track) ->
settle -> capture 12 s @192 kHz WASAPI exclusive -> stop -> logcat evidence.

No absolute-dB claims; only within/between-group relations (protocol §6).
"""
import os
import re
import subprocess
import sys
import time

import numpy as np
import sounddevice as sd
from scipy.signal import welch

sys.path.insert(0, r"H:\ALL_TO_DSD	ools")
from b1_confirm import IN_IDX          # noqa: E402  (WASAPI line-in index)

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

ADB = r"C:\Android\Sdk\platform-tools\adb.exe"
SER = "?"
TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
ARCH = r"H:\ALL_TO_DSD\vendor_pull\runtime_logs\mode_ab"
RATE = 192000
CH = 2
TRACK = "1k_6dBFS"            # 30 s file; we stop well before the end
CAP_SECS = 12.0
SETTLE = 3.0
LEVELS = [0, 1, 2, 3]
REPS = 2

BANDS = [(10000, 20000), (20000, 40000), (40000, 80000), (80000, 96000)]
TONE_BAND = (940.0, 1060.0)
REF_BAND = (100.0, 9000.0)     # gain reference, tone region excluded
NPER = 262144


def sh(*args, timeout=30):
    r = subprocess.run([ADB, "-s", SER] + list(args), capture_output=True,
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


def volume_snapshot():
    out = sh("shell", "dumpsys", "audio")
    m = re.search(r"STREAM_MUSIC[^:]*:\s*.*?(?:volume[^\d]*)(\d+)", out, re.S)
    v = sh("shell", "media", "volume", "--get", "--stream", "3").strip()
    return v.splitlines()[-1] if v else (m.group(1) if m else "?")


def wait_playing(deadline_s=30.0):
    """Playback must be state 3 (playing) on OUR track, position < 8 s (fresh).
    The play key can be swallowed right after a track selection, so re-send."""
    t0 = time.time()
    last_send = 0.0
    while time.time() - t0 < deadline_s:
        st, pos, ds = session()
        if TRACK.lower() in ds.lower() and st == "3" and 0 <= pos < 8:
            return True, "%s pos=%ds" % (ds, pos)
        if time.time() - last_send > 2.0:
            sh("shell", "cmd", "media_session", "dispatch", "play")
            last_send = time.time()
        time.sleep(0.5)
    return False, "%s" % (session(),)


def restart_track():
    """Select 1k_6dBFS in the queue then press play, so the FiiO audio
    service re-runs its config path and re-reads
    persist.sys.pcm2dsd.level.  A pause->play resume does NOT reconfig
    (probe found this the hard way); next/previous only SELECT, and the
    queue does not wrap at its ends."""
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
            if ds == last:      # queue end, no wrap: switch direction
                break
            last = ds
        if found:
            break
    if not found:
        return False, "never reached %s (session %r)" % (TRACK, session())
    # parked at the end of the 30 s file?  'previous' with pos > 3 s restarts
    # the current track from 0 (standard Android semantics)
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
                         dtype="float32", extra_settings=ws, blocksize=0)
    chunks = []
    with rec:
        rec.start()
        got = 0
        while got < need:
            data, dropped = rec.read(min(48000, need - got))
            chunks.append(data.copy())
            got += data.shape[0]
    a = np.concatenate(chunks, axis=0)
    assert a.shape[0] == need, "capture short: %d" % a.shape[0]
    return a


def logcat_config_evidence():
    out = sh("shell", "logcat", "-d", "-v", "time")
    lines = [l for l in out.splitlines()
             if re.search(r"mode (PCMTODSD|ALLTO32BIT)|p2d is "
                          r"enable|p2d=0|start_service_action: "
                          r"convert_size|match_audio_hardware_params", l)]
    return lines[-20:]


def band_db(f, p, lo, hi, ref):
    m = (f >= lo) & (f < hi)
    return 10 * np.log10(max(p[m].sum(), 1e-300) / ref)


def analyse(a):
    x = a.astype(np.float64).mean(axis=1)
    f, p = welch(x, fs=RATE, window="hann", nperseg=NPER,
                 noverlap=NPER // 2, detrend="constant",
                 scaling="density", return_onesided=True)
    mt = (f >= TONE_BAND[0]) & (f < TONE_BAND[1])
    tone = p[mt].sum()
    mr = (f >= REF_BAND[0]) & (f < REF_BAND[1]) & ~mt
    ref = p[mr].sum()
    out = {"tone_rel_fs": 10 * np.log10(max(tone, 1e-300)) / 1 + 0.0,
           "bands": {}}
    out["tone_rel_fs"] = 10 * np.log10(max(tone, 1e-300))
    for lo, hi in BANDS:
        out["bands"]["%d-%dk" % (lo // 1000, hi // 1000)] = band_db(f, p, lo, hi, tone)
    out["tone_rel_ref"] = 10 * np.log10(max(tone, 1e-300) / max(ref, 1e-300))
    return out


def main():
    global LEVELS, REPS
    if "probe" in sys.argv:
        LEVELS, REPS = [0], 1
    for a in sys.argv[1:]:
        if a.startswith("levels="):
            LEVELS = [int(x) for x in a.split("=")[1].split(",")]
        elif a.startswith("reps="):
            REPS = int(a.split("=")[1])
    os.makedirs(ARCH, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    vol0 = volume_snapshot()
    print("volume snapshot: %s" % vol0)
    lv = sh("shell", "getprop", "persist.sys.all.to.dsd").strip()
    assert lv == "1", "All-To-DSD must be ON for this experiment (got %r)" % lv

    sh("shell", "cmd", "media_session", "dispatch", "stop")
    time.sleep(1.0)
    ok, ds = restart_track()
    if not ok:
        raise SystemExit("ABORT: could not start %s (%s)" % (TRACK, ds))
    print("track started: %s" % ds)
    sh("shell", "cmd", "media_session", "dispatch", "pause")

    results = {}
    for level in LEVELS:
        for rep in range(REPS):
            tag = "L%d_r%d" % (level, rep)
            sh("shell", "cmd", "media_session", "dispatch", "pause")
            time.sleep(1.0)
            sh("shell", "setprop", "persist.sys.pcm2dsd.level", str(level))
            time.sleep(0.8)
            sh("shell", "logcat", "-c")
            ok, ds = restart_track()
            if not ok:
                raise SystemExit("ABORT %s: session %r" % (tag, ds))
            time.sleep(SETTLE)
            a = capture(CAP_SECS)
            sh("shell", "cmd", "media_session", "dispatch", "stop")
            np.save(os.path.join(TMP, "modeab_%s.npy" % tag), a)
            ev = logcat_config_evidence()
            fresh = any(("start_service_action" in l or
                         "start_config_params" in l) for l in ev)
            p2d = any("PCMTODSD" in l for l in ev)
            if not (fresh and p2d):
                raise SystemExit("ABORT %s: fresh_config=%s p2d=%s -> "
                                 "level prop may not have been re-read"
                                 % (tag, fresh, p2d))
            with open(os.path.join(ARCH, "logcat_%s.txt" % tag), "w",
                      encoding="utf-8", errors="replace") as fh:
                fh.write("\n".join(ev))
            m = analyse(a)
            results[tag] = m
            print("%s  tone=%7.2f dBFS  tone/ref=%7.2f  %s" %
                  (tag, m["tone_rel_fs"], m["tone_rel_ref"],
                   "  ".join("%s=%6.2f" % (k, v)
                             for k, v in m["bands"].items())))
            print("        fresh config + PCMTODSD confirmed")
    vol1 = volume_snapshot()
    print("volume after: %s (unchanged: %s)" % (vol1, vol0 == vol1))

    import json
    with open(os.path.join(ARCH, "results.json"), "w") as fh:
        json.dump(results, fh, indent=1)

    if len(results) < 8 and "probe" not in sys.argv and not any(
            a.startswith("levels=") for a in sys.argv):
        print("\n=== probe capture only (%d run) - no pair/group table ==="
              % len(results))
        return

    print("\n=== pair / group table (dB, normalised by tone band power) ===")
    names = ["%d-%dk" % (lo // 1000, hi // 1000) for lo, hi in BANDS]
    hdr = "band      L0     L1     L2     L3   | d(0,1) d(2,3) | group d | repeatability max"
    print(hdr)
    for b in names:
        v = [results["L%d_r%d" % (l, r)]["bands"][b] for l in LEVELS for r in range(REPS)]
        m = [0.5 * (v[2 * l] + v[2 * l + 1]) for l in range(4)]
        rep = max(abs(v[2 * l] - v[2 * l + 1]) for l in range(4))
        print("%-8s %6.2f %6.2f %6.2f %6.2f | %6.2f %6.2f | %+7.2f | %.2f"
              % (b, m[0], m[1], m[2], m[3],
                 m[1] - m[0], m[3] - m[2], 0.5 * (m[2] + m[3]) - 0.5 * (m[0] + m[1]), rep))
    tr = [results["L%d_r%d" % (l, r)]["tone_rel_fs"] for l in LEVELS for r in range(REPS)]
    mt = [0.5 * (tr[2 * l] + tr[2 * l + 1]) for l in range(4)]
    print("tone(dBFS) %6.2f %6.2f %6.2f %6.2f | group d = %+7.2f  (P4 predicts -1.16)"
          % (mt[0], mt[1], mt[2], mt[3],
             0.5 * (mt[2] + mt[3]) - 0.5 * (mt[0] + mt[1])))


if __name__ == "__main__":
    main()
