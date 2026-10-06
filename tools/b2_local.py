# -*- coding: utf-8 -*-
"""Local-playback OFF/ON A/B -- the real counterpart of 0x19d90.

Why this exists
---------------
Section 37 established that the USB DAC path is gated off inside
libfiioaudio (`get_alltodsd_config` forces 0 when `sys.usb.config` is
`uac2`/`uac2,adb`) and is served by /system/bin/fiiouac instead.  Every
excess-spectrum result from round 36 therefore measured the WRONG object.
The counter-part of the reverse-engineered `0x19d90` is JM21 *local*
playback, which does go through the primary HAL.

Chain for this round:

    test tone (FLAC)  ->  /sdcard/Music  ->  com.fiio.music  ->  primary HAL
                                                            ->  All-To-DSD 0x19d90
    line out 3.5 mm  ->  PC line-in (exclusive, 192 kHz)

The PC plays nothing at all here, so USB DAC is out of the picture and ADB
stays available throughout.

Subcommands
-----------
    prep        encode + push the tones, trigger a media scan
    vol         show / set STREAM_MUSIC so the level is fixed and known
    rec off     record every track with All-To-DSD OFF   (you press play)
    rec on      record every track with All-To-DSD ON    (you press play)
    shaper N    set persist.sys.dsd.shaper.coeffs (2 / 1 / 0)
    report      coherent detection, validity grading, linear-power excess

Tone measurement uses the same known-frequency matched filter as
tools/b1_confirm.py -- no FFT peak search anywhere.
"""
import json
import os
import struct
import subprocess
import sys
import time

import numpy as np
import sounddevice as sd

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
import b1_confirm as B1                                    # noqa: E402
from b1_confirm import (psd, band_power, metrics, grade, INBAND,  # noqa: E402
                        OOB, RATE, CH, IN_IDX, OUT_IDX)

TMP = r"C:\Users\18785\AppData\Local\Temp\opencode"
SRC = os.path.join(TMP, "b2")
DEST = "/sdcard/Music/ALLTODSD"
LEVELS = [-15.0, -20.0, -25.0, -30.0, -10.0, -6.0]
# -15 dBFS is the primary discrimination point: with ~28-30 dB of system
# attenuation the tone should land near -44..-46 dBFS, still ~20 dB above
# the -66.9 dBFS idle floor, while staying clear of the common-path
# overload seen at -6 dBFS.


def tags(only=None):
    lv = [x for x in LEVELS if only is None or int(-x) in only]
    return ["silence"] + ["m%ddBFS" % int(-x) for x in lv]
DURATION = 25.0
TONE = 1000.0
FS24 = 8388607.0


ADB = os.environ.get("ADB", r"C:\Android\Sdk\platform-tools\adb.exe")


def sh(*args, **kw):
    # dumpsys output carries UTF-8 Chinese; the Windows locale codec is GBK,
    # so decoding has to be pinned or subprocess raises UnicodeDecodeError.
    kw.setdefault("encoding", "utf-8")
    kw.setdefault("errors", "replace")
    r = subprocess.run([ADB] + list(args), capture_output=True, **kw)
    return (r.stdout or "").strip()


# --------------------------------------------------------------------- prep
def cmd_prep():
    os.makedirs(SRC, exist_ok=True)
    print("=== 1. build 24-bit WAV sources ===")
    n = int(round(RATE * (DURATION + 5.0)))
    t = np.arange(n) / RATE
    cases = [("silence", np.zeros(n))]
    for lv in LEVELS:
        cases.append(("1k_%ddBFS" % int(-lv),
                      10 ** (lv / 20.0) * np.sin(2 * np.pi * TONE * t)))
    wavs = []
    for name, mono in cases:
        p = os.path.join(SRC, "%s.wav" % name)
        B1.write_wav24(p, mono, RATE)
        print("   %-24s peak %+7.3f dBFS" % (name, 20 * np.log10(
            float(np.max(np.abs(mono))) + 1e-30) if np.max(np.abs(mono)) > 0 else -999))
        wavs.append(p)

    print("\n=== 2. encode to FLAC (24-bit, lossless) ===")
    flacs = []
    for p in wavs:
        q = os.path.splitext(p)[0] + ".flac"
        r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p,
                            "-c:a", "flac", "-sample_fmt", "s32", q],
                           capture_output=True, text=True)
        if r.returncode != 0:
            print("   ffmpeg FAILED for %s: %s" % (p, r.stderr.strip()[:120]))
            continue
        print("   %-24s %6.2f MB" % (os.path.basename(q),
                                     os.path.getsize(q) / 1e6))
        flacs.append(q)

    print("\n=== 3. push to %s ===" % DEST)
    sh("shell", "mkdir", "-p", DEST)
    for q in flacs:
        tgt = "%s/%s" % (DEST, os.path.basename(q))
        r = subprocess.run([ADB, "push", q, tgt], capture_output=True, text=True)
        print("   %-30s %s" % (os.path.basename(q),
                               "ok" if r.returncode == 0 else "FAILED"))

    print("\n=== 4. media scan so com.fiio.music sees them ===")
    sh("shell", "am", "broadcast", "-a", "android.intent.action.MEDIA_SCANNER_SCAN_FILE",
       "-d", "file://%s" % DEST)
    time.sleep(2)
    print(subprocess.run([ADB, "shell", "ls", "-l", DEST],
                         capture_output=True, text=True).stdout)


# ------------------------------------------------------------------ volume
def cmd_vol():
    out = sh("shell", "dumpsys", "audio")
    mx = None
    for ln in out.splitlines():
        if "- STREAM_MUSIC:" in ln:
            pass
        if "Max:" in ln and mx is None:
            pass
    print("current STREAM_MUSIC:")
    print(subprocess.run(["adb", "shell", "dumpsys", "audio"],
                         capture_output=True, text=True).stdout.split("STREAM_MUSIC")[1][:200]
          if "STREAM_MUSIC" in out else "  (not found)")
    print("\nto set: adb shell media volume --stream 3 --set <n>")
    print("  leave it FIXED for the whole round; it is part of the chain gain.")


# -------------------------------------------------------------------- shaper
def cmd_shaper(n):
    if str(n) not in ("0", "1", "2"):
        raise SystemExit("shaper must be 0, 1 or 2")
    sh("shell", "setprop", "persist.sys.dsd.shaper.coeffs", str(n))
    got = sh("shell", "getprop", "persist.sys.dsd.shaper.coeffs")
    print("persist.sys.dsd.shaper.coeffs = '%s'" % got)
    zp = {2: "12.00 kHz", 1: "21.08 kHz", 0: "25.42 kHz"}
    print("shaper %s : order %s, NTF zero pair at ~%s @ DSD64"
          % (got, {"2": "4", "1": "6", "0": "8"}.get(got, "?"), zp.get(int(got) if got else -1, "?")))
    print("if the property is empty the firmware default (2) applies -- "
          "a HAL restart may be needed for a change to take effect.")


# ------------------------------------------------------------------ capture
# row positions in com.fiio.music's folder listing of /Music/ALLTODSD,
# read off a screenshot of the "文件夹" tab (sorted by name, 100 px pitch)
ROW_Y = {"silence": 884, "m30dBFS": 784, "m25dBFS": 684, "m20dBFS": 584,
         "m15dBFS": 484, "m10dBFS": 384, "m6dBFS": 284}


def trigger(tg):
    """Select the track and start it, BEFORE the capture stream is opened.

    Doing this inside the capture window starves the PortAudio thread: the
    adb subprocesses starve it and the stream then delivers at ~0.3x real
    time, so a 25 s capture takes 90 s of wall clock.  The track is 30 s, so
    starting playback first and then recording still leaves ~25 s of tone.
    """
    sh("shell", "cmd", "media_session", "dispatch", "stop")
    time.sleep(0.8)
    sh("shell", "input", "tap", "300", str(ROW_Y[tg]))
    time.sleep(1.5)
    sh("shell", "cmd", "media_session", "dispatch", "play")
    st, desc, ps = session_state()
    for _ in range(20):
        try:
            if int(ps) >= 1500:
                break
        except ValueError:
            pass
        time.sleep(0.5)
        st, desc, ps = session_state()
    print("      session state=%s pos=%s track=%s" % (st, ps, desc))
    if st != "2":
        print("      WARNING: session is not in PLAYING state")


def session_state():
    out = sh("shell", "dumpsys", "media_session")
    st = desc = pos = "?"
    for ln in out.splitlines():
        if "state=PlaybackState" in ln:
            for tok in ln.split():
                if tok.startswith("state="):
                    st = tok.split("=")[1].rstrip(",")
                if tok.startswith("position="):
                    pos = tok.split("=")[1].rstrip(",")
        if "description=" in ln:
            desc = ln.split("description=")[1].split(",")[0].strip()
    return st, desc, pos


def record(out_path, trigger_fn=None, seconds=DURATION):
    """Record line-in only.  The device plays; the PC plays nothing.

    The stream is opened and started BEFORE the playback trigger fires, so
    the capture covers the track from its very first sample.
    """
    need = int(RATE * seconds)
    ws = sd.WasapiSettings(exclusive=True, auto_convert=False)
    rec = sd.InputStream(device=IN_IDX, samplerate=RATE, channels=CH,
                         dtype="float32", extra_settings=ws)
    chunks = []
    with rec:
        rec.start()
        if trigger_fn:
            trigger_fn()
        pos, t0 = 0, time.time()
        while pos < need:
            n = min(32768, need - pos)
            b, of = rec.read(n)
            if of:
                rec.abort()
                raise RuntimeError("record overrun")
            chunks.append(b.copy())
            pos += n
    arr = np.concatenate(chunks, axis=0)
    np.save(out_path, arr)
    return arr, time.time() - t0


def cmd_rec(state):
    if state not in ("off", "on"):
        raise SystemExit("rec needs 'off' or 'on'")
    st_now = sh("shell", "getprop", "persist.sys.all.to.dsd")
    usb = sh("shell", "getprop", "sys.usb.config")
    print("\n" + "=" * 78)
    print("  All-To-DSD property persist.sys.all.to.dsd = '%s'  (want '%s')"
          % (st_now, "1" if state == "on" else "0"))
    print("  sys.usb.config = '%s'   (must NOT be uac2, or the gate turns"
          " All-To-DSD off and this round measures nothing)" % usb)
    if "uac2" in usb:
        raise SystemExit("ABORT: sys.usb.config is '%s' -> UAC2 gate active" % usb)
    if st_now != ("1" if state == "on" else "0"):
        raise SystemExit("ABORT: property does not match the requested state")
    print("=" * 78)
    only = {int(a) for a in sys.argv[3:] if a.lstrip("-").isdigit()}
    for tg in tags(only):
        out = os.path.join(TMP, "b2_%s_%s.npy" % (tg, state))
        fn = "silence.flac" if tg == "silence" else \
            "1k_%ddBFS.flac" % int(tg.replace("m", "").replace("dBFS", ""))
        print("\n--- %-11s (%s/%s)" % (tg, DEST, fn))
        if os.path.exists(out) and "force" not in sys.argv:
            m = metrics(out)
            print("    reuse existing capture")
            print("    peak %7.2f  rms %7.2f  clip %.4f%%"
                  % (m["peak_db"], m["rms_db"], m["clip_rate"] * 100))
            if tg != "silence":
                g, why = grade(m)
                print("    tone %7.2f dBFS  margin %5.1f dB  -> %s%s"
                      % (m["tone_db"], m["tone_margin"], g,
                         ("  <- " + "; ".join(why)) if why else ""))
            continue
        arr, wall = record(out, trigger_fn=(lambda t=tg: trigger(t)))
        st, desc, ps = session_state()
        m = metrics(out)
        print("    %.1f s captured | session state=%s pos=%s track=%s"
              % (wall, st, ps, desc))
        print("    peak %7.2f  rms %7.2f  clip %.4f%%"
              % (m["peak_db"], m["rms_db"], m["clip_rate"] * 100))
        if tg == "silence":
            print("    (silence: no tone expected)")
        else:
            g, why = grade(m)
            print("    tone %7.2f dBFS  phase %6.1f deg  margin %5.1f dB  -> %s%s"
                  % (m["tone_db"], m["tone_phase"], m["tone_margin"], g,
                     ("  <- " + "; ".join(why)) if why else ""))
        sh("shell", "cmd", "media_session", "dispatch", "stop")


# ------------------------------------------------------------------- report
def cmd_report():
    res = {}
    for st in ("off", "on"):
        res[st] = {}
        for tg in tags():
            p = os.path.join(TMP, "b2_%s_%s.npy" % (tg, st))
            if os.path.exists(p):
                res[st][tg] = metrics(p)
    if not res.get("off") or not res.get("on"):
        print("need both runs; have off=%d on=%d"
              % (len(res.get("off", {})), len(res.get("on", {}))))
        return

    print("=" * 104)
    print("per-file metrics (local playback, coherent detection at exactly 1 kHz)")
    print("=" * 104)
    print("%-11s %-4s %7s %8s %9s %8s %8s %8s %7s  %s"
          % ("level", "st", "secs", "peak dB", "tone dB", "phase", "margin",
             "vs analog", "in-band", "grade"))
    for tg in tags():
        for st in ("off", "on"):
            m = res[st].get(tg)
            if not m:
                continue
            g, why = grade(m)
            print("%-11s %-4s %7.1f %8.2f %9.2f %8.2f %8.1f %8.1f %8.2f %7.3f  %s%s"
                  % (tg, st, m["secs"], m["peak_db"], m["tone_db"], m["tone_phase"],
                     m["tone_margin"], m["tone_snr"], 10 * np.log10(m["inband_pow"]),
                     m["clip_rate"] * 100, g, ("  <- " + "; ".join(why)) if why else ""))

    print("\nON vs OFF, linear power, ON rescaled by the coherent tone ratio")
    print("=" * 104)
    print("%-11s %-8s %10s %10s %10s %10s %10s  %s"
          % ("level", "grade", "tone gain", "in-band d", "in-band dON",
             "out-band d", "out-band dON", "in-band verdict"))
    trend = []
    for lv in LEVELS:
        tg = "m%ddBFS" % int(-lv)
        mo, mn = res["off"].get(tg), res["on"].get(tg)
        if not mo or not mn:
            continue
        go, _ = grade(mo)
        gn, _ = grade(mn)
        g = "INVALID" if "INVALID" in (go, gn) else ("WEAK" if "WEAK" in (go, gn) else "VALID")
        gain = mn["tone_pow"] / mo["tone_pow"] if mo["tone_pow"] > 0 else float("nan")
        sc = 1.0 / gain if np.isfinite(gain) and gain > 0 else float("nan")
        ib_o = mo["inband_pow"]
        ib_n = mn["inband_pow"] * sc
        ob_o = sum(mo["bands"][l] for l in OOB)
        ob_n = sum(mn["bands"][l] for l in OOB) * sc
        d_ib = 10 * np.log10(ib_n / ib_o) if ib_o > 0 else float("nan")
        d_ob = 10 * np.log10(ob_n / ob_o) if ob_o > 0 else float("nan")
        trend.append((lv, g, d_ib, d_ob))
        print("%-11s %-8s %10.2f %10.2f %10.2f %10.2f %10.2f  %s"
              % ("%+d dBFS" % lv, g, 10 * np.log10(gain) if gain > 0 else float("nan"),
                 10 * np.log10(ib_o), 10 * np.log10(ib_n),
                 10 * np.log10(ob_o), 10 * np.log10(ob_n),
                 "no change" if abs(d_ib) < 0.5 else
                 ("WORSE by %.2f dB" % d_ib if d_ib > 0 else "BETTER by %.2f dB" % -d_ib)))

    print("\n" + "=" * 104)
    print("in-band delta vs input level  (the one thing this round is for)")
    print("=" * 104)
    vs = [t for t in trend if t[1] == "VALID"]
    wk = [t for t in trend if t[1] == "WEAK"]
    for lv, g, d_ib, d_ob in vs + wk:
        print("  %-10s %-8s in-band %+7.2f dB   out-band %+7.2f dB"
              % ("%+d dBFS" % lv, g, d_ib, d_ob))
    if not vs:
        print("\n  no VALID level; trend cannot be drawn.")
        return
    ds = [t[2] for t in vs]
    spread = max(ds) - min(ds)
    mean = float(np.mean(ds))
    print("\n  valid points: %d   in-band delta mean %+.2f dB   spread %.2f dB"
          % (len(vs), mean, spread))
    if abs(mean) < 0.5 and spread < 1.0:
        print("  -> NO measurable in-band effect at any non-overload level.")
    elif spread < 1.5:
        print("  -> level-INDEPENDENT in-band change: a fixed ON floor, not")
        print("     a signal-dependent term.")
    else:
        print("  -> level-DEPENDENT: fixed noise plus a signal-related term.")

    with open(os.path.join(TMP, "b2_report.json"), "w", encoding="utf-8") as fh:
        json.dump([{"level": lv, "grade": g, "inband_db": d_ib, "outband_db": d_ob}
                   for lv, g, d_ib, d_ob in trend], fh, indent=2)
    print("\nwrote b2_report.json")


if __name__ == "__main__":
    a = sys.argv[1:] or ["report"]
    {"prep": lambda: cmd_prep(), "vol": cmd_vol, "report": cmd_report,
     "rec": lambda: cmd_rec(sys.argv[2] if len(sys.argv) > 2 else "off"),
     "shaper": lambda: cmd_shaper(sys.argv[2] if len(sys.argv) > 2 else "2")}[a[0]]()