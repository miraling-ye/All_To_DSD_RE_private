# -*- coding: utf-8 -*-
"""Capture helper for the local-playback round: you press play, this records.

The PC line-in cannot be read at wall-clock speed on this machine -- every
rate PortAudio will open exclusively comes out at 0.26x-0.63x real time.
The samples are still correct (a 1 kHz test tone lands at 1 kHz with a 40 dB
matched-filter margin), so the captures are valid, they just take longer.
That is fine; nothing here depends on wall time.

Usage
    python tools/b2_capture.py <state> <track> [seconds] [presleep]

    state    off | on     (only used to name the output file)
    track    silence | 15 | 20 | 25 | 30 | 10 | 6   (dBFS)
    seconds  audio seconds to capture (default 6)
    presleep seconds to wait after asking you to press play (default 4)

It prints the track to play, waits, records, then immediately verifies the
coherent 1 kHz tone so a silent or wrong-track capture cannot pass unnoticed.
No adb call happens inside the capture window.
"""
import os
import subprocess
import sys
import time

import numpy as np
import sounddevice as sd

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
from b1_confirm import metrics, grade, RATE, CH, IN_IDX          # noqa: E402

ADB = r"C:\Android\Sdk\platform-tools\adb.exe"
TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
NAMES = {6: "1k_6dBFS.flac", 10: "1k_10dBFS.flac", 15: "1k_15dBFS.flac",
         20: "1k_20dBFS.flac", 25: "1k_25dBFS.flac", 30: "1k_30dBFS.flac"}


def sh(*a):
    r = subprocess.run([ADB] + list(a), capture_output=True,
                       encoding="utf-8", errors="replace")
    return (r.stdout or "").strip()


def session():
    out = sh("shell", "dumpsys", "media_session")
    import re
    st = re.search(r"PlaybackState \{state=(\d+)", out)
    ps = re.search(r"position=(\d+)", out)
    ds = re.search(r"description=([^,]*)", out)
    return (st.group(1) if st else "?",
            ps.group(1) if ps else "?",
            (ds.group(1).strip() if ds else "?"))


def main():
    state = sys.argv[1] if len(sys.argv) > 1 else "off"
    track = sys.argv[2] if len(sys.argv) > 2 else "15"
    secs = float(sys.argv[3]) if len(sys.argv) > 3 else 6.0
    pre = float(sys.argv[4]) if len(sys.argv) > 4 else 4.0
    tag = "silence" if track == "silence" else "m%sdBFS" % track
    fn = "silence.flac" if track == "silence" else NAMES[int(track)]

    usb = sh("shell", "getprop", "sys.usb.config")
    dsd = sh("shell", "getprop", "persist.sys.all.to.dsd")
    if "uac2" in usb:
        raise SystemExit("ABORT: sys.usb.config=%s -> UAC2 gate active" % usb)
    if dsd != ("1" if state == "on" else "0"):
        raise SystemExit("ABORT: persist.sys.all.to.dsd=%s but state=%s"
                         % (dsd, state))

    print("  All-To-DSD=%s (prop '%s'),  sys.usb.config='%s'  -> gate inactive"
          % (state.upper(), dsd, usb))
    print("\n  >>> 请在 com.fiio.music 的 /Music/ALLTODSD 列表里点 %s" % fn)
    print("  >>>  (列表在「文件夹」标签 -> 内置存储 -> Music -> ALLTODSD)")
    print("  >>>  %.0f s 后开始录音，录 %.0f s 音频" % (pre, secs))
    # Wait for the EXPECTED track to actually be playing instead of guessing
    # a sleep.  A fixed sleep races the user and silently records the
    # previous track instead, which then lands in the wrong .npy file.
    want = fn[:-5]
    deadline = time.time() + max(25.0, pre * 6)
    loaded = False
    while time.time() < deadline:
        st, ps, ds = session()
        if want.lower() in ds.lower():
            loaded = True
            if st == "2":
                break
            # the row tap only SELECTS; pressing play is our job
            sh("shell", "cmd", "media_session", "dispatch", "play")
        time.sleep(1.0)
    ok = loaded and session()[0] == "2"
    st0, ps0, ds0 = session()
    print("  session at capture start: state=%s pos=%s track=%s%s"
          % (st0, ps0, ds0, "" if ok else "   <-- NOT PLAYING, aborting"))
    if not ok:
        raise SystemExit("  '%s' never reached PLAYING; refusing to save a "
                         "mislabelled capture" % want)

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
                raise SystemExit("  OVERRUN - capture aborted")
            chunks.append(b.copy())
            pos += n
    el = time.time() - t0
    arr = np.concatenate(chunks, axis=0)
    out = os.path.join(TMP, "b2_%s_%s.npy" % (tag, state))
    np.save(out, arr)

    m = metrics(out)
    print("\n  captured %d frames (%.0f s of audio) in %.1f s wall (%.2fx)"
          % (arr.shape[0], arr.shape[0] / RATE, el, secs / el))
    print("  peak %7.2f  rms %7.2f  clip %.4f%%"
          % (m["peak_db"], m["rms_db"], m["clip_rate"] * 100))
    if tag == "silence":
        ok = m["tone_margin"] < 25
        print("  baseline floor captured -> %s"
              % ("OK, no tone as expected" if ok else "WARNING: tone present in silence"))
    else:
        g, why = grade(m)
        print("  coherent 1 kHz: %7.2f dBFS  phase %6.1f deg  margin %5.1f dB  -> %s%s"
              % (m["tone_db"], m["tone_phase"], m["tone_margin"], g,
                 ("  <- " + "; ".join(why)) if why else ""))
        ok = m["tone_margin"] >= 20 and m["clip_rate"] == 0
        print("  -> %s" % ("USABLE" if ok else "NOT USABLE, re-record this track"))
    print("  saved %s" % os.path.basename(out))


if __name__ == "__main__":
    main()