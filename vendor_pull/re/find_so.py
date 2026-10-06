"""Find libfiioaudio.so in the 1.0.8 full payload.

The payload mixes REPLACE (raw) and REPLACE_XZ (XZ) operations, so the data
section cannot be decompressed as one stream.  Instead: locate every XZ stream
header in the data section, decompress each one, and search the result.  The
library's .dynstr contains the exported name "get_pcm2dsd_data", which shows up
verbatim in the reconstructed ext4 image.
"""
import lzma
import struct
import sys
import zipfile

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

XZ = b"\xfd7zXZ\x00"
NEEDLE = b"get_pcm2dsd_data\x00"


def geometry(z):
    with zipfile.ZipFile(z) as zz, zz.open("payload.bin") as f:
        assert f.read(4) == b"CrAU"
        ver, msz = struct.unpack(">QQ", f.read(16))
        msig, = struct.unpack(">I", f.read(4))
        total = zz.getinfo("payload.bin").file_size
    return 24 + msz + msig, total


def find_xz(zpath):
    ds, total = geometry(zpath)
    print("data section %d..%d" % (ds, total))
    z = zipfile.ZipFile(zpath)
    offs = []
    with z.open("payload.bin") as f:
        f.seek(ds)
        base = ds
        prev = b""
        while True:
            buf = f.read(1 << 24)
            if not buf:
                break
            d = prev + buf
            i = 0
            while True:
                j = d.find(XZ, i)
                if j < 0:
                    break
                offs.append(base - len(prev) + j)
                i = j + 1
            base += len(buf)
            prev = d[-5:]
    print("XZ stream headers found: %d" % len(offs))
    return z, ds, offs


def try_stream(f, off):
    f.seek(off)
    dec = lzma.LZMADecompressor(format=lzma.FORMAT_XZ)
    win = b""
    got = 0
    hit = -1
    while True:
        raw = f.read(1 << 22)
        if not raw:
            break
        try:
            out = dec.decompress(raw, 1 << 24)
        except lzma.LZMAError:
            return None
        if out:
            got += len(out)
            win += out
            if hit < 0:
                k = win.find(NEEDLE)
                if k >= 0:
                    hit = got - len(win) + k
            if len(win) > (4 << 20):
                win = win[-(1 << 20):]
        if dec.eof:
            break
    return got, hit, win


def main(zpath, tag):
    z, ds, offs = find_xz(zpath)
    results = []
    with z.open("payload.bin") as f:
        for n, o in enumerate(offs):
            try:
                r = try_stream(f, o)
            except Exception as e:
                r = None
            if not r:
                continue
            got, hit, win = r
            if got > 1_000_000:
                print("  [%3d] off=%-12d inflated=%-12d %s"
                      % (n, o, got, ">>> NEEDLE" if hit >= 0 else ""))
            if hit >= 0:
                results.append((o, got, hit, win))
    if not results:
        print("  needle not found in any XZ stream")
        return
    o, got, hit, win = results[0]
    print("  needle in stream at payload offset %d, inflated size %d, hit at +%d" % (o, got, hit))
    st = win.rfind(b"\x7fELF", 0, hit)
    if st < 0:
        print("  no ELF magic in the kept window (%d bytes)" % len(win))
        return
    e_shoff, = struct.unpack_from("<Q", win, st + 0x28)
    e_shentsize, e_shnum = struct.unpack_from("<HH", win, st + 0x3a)
    end = e_shoff + e_shentsize * e_shnum
    print("  ELF at win+%d  e_shoff=%d e_shnum=%d  -> file size ~%d" % (st, e_shoff, e_shnum, end))
    blob = win[st:st + end] if st + end <= len(win) else None
    if blob:
        out = "vendor_pull/re/versions/libfiioaudio-%s.so" % tag
        import os
        os.makedirs(os.path.dirname(out), exist_ok=True)
        open(out, "wb").write(blob)
        print("  wrote %s (%d bytes)" % (out, len(blob)))
    else:
        print("  file end beyond kept window; need a bigger tail buffer")


if __name__ == "__main__":
    main("JM21-update-1.0.8.zip", "1.0.8")