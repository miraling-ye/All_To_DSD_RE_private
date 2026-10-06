import hashlib
import os
import re
import sys
import zipfile

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

APK = r"C:\Users\18785\AppData\Local\Temp\opencode\apk\FiiOMusic_device.apk"
OTA_SO = r"H:\ALL_TO_DSD\vendor_pull\lib64\libfiioaudio.so"

z = zipfile.ZipFile(APK)

print("=== native libraries ===")
libs = [n for n in z.namelist() if n.startswith("lib/") and n.endswith(".so")]
for n in sorted(libs):
    print("  %-52s %9d" % (n, z.getinfo(n).file_size))

print()
print("=== ABI set ===")
abis = sorted({n.split("/")[1] for n in libs})
print("  ", abis)

print()
print("=== libfiioaudio.so: device APK vs extracted OTA copy ===")
apk_so = "lib/arm64-v8a/libfiioaudio.so"
if apk_so in z.namelist():
    a = z.read(apk_so)
    print("  APK  : %d bytes  sha256=%s" % (len(a), hashlib.sha256(a).hexdigest()[:24]))
    if os.path.exists(OTA_SO):
        b = open(OTA_SO, "rb").read()
        print("  OTA  : %d bytes  sha256=%s" % (len(b), hashlib.sha256(b).hexdigest()[:24]))
        print("  identical:", a == b)
    else:
        print("  OTA copy not present at", OTA_SO)
else:
    print("  %s NOT in APK" % apk_so)
    print("  candidates:", [n for n in libs if "fiioaudio" in n.lower()])

print()
print("=== DSD rate / mode strings across the APK ===")
PATS = {
    "DSD standard rates": rb"2822400|5644800|11289600|22579200",
    "DSD labels": rb"DSD\s?64|DSD\s?128|DSD\s?256|DSD\s?512",
    "pcm2dsd / shaper": rb"pcm2dsd|shaper|Shaper|SHAPER",
    "all-to-dsd": rb"[Aa]ll\s?[Tt]o\s?DSD|all2dsd|all_to_dsd|AllToDSD|ALL_TO_DSD",
    "native method names": rb"native\s+\w+|\(\)V|nativeInit|nativeStart",
    "JNI markers": rb"com/fiio|com\.fiio|JNI_OnLoad|RegisterNatives",
    "sample rate keywords": rb"sampleRate|sample_rate|PCM_RATE|bitDepth|bit_depth|blockSize|block_size",
}
blob_names = [n for n in z.namelist()
              if n.endswith((".dex", ".so", ".xml", ".arsc", ".json", ".txt"))
              or n in ("resources.arsc",)]
hits = {k: [] for k in PATS}
for n in blob_names:
    try:
        d = z.read(n)
    except Exception:
        continue
    for k, p in PATS.items():
        for m in re.finditer(p, d):
            s = max(0, m.start() - 40)
            ctx = d[s:m.end() + 40]
            txt = re.sub(rb"[^\x20-\x7e]{1,}", b" ", ctx).decode("ascii", "replace")
            txt = re.sub(r"\s+", " ", txt).strip()
            if txt and len(hits[k]) < 14:
                hits[k].append((n, txt))
for k, v in hits.items():
    print("--- %s : %d hit(s)" % (k, len(v)))
    for n, t in v[:14]:
        print("    [%s] %s" % (n, t[:110]))

print()
print("=== dex files ===")
for n in sorted(x for x in z.namelist() if x.endswith(".dex")):
    print("  %-40s %9d" % (n, z.getinfo(n).file_size))