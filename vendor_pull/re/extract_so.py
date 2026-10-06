import lzma
import os
import struct
import sys
import zipfile

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

NEEDLE = b"get_pcm2dsd_data\x00"
TARGETS = [1298689518, 1373436262]
Z = "JM21-update-1.0.8.zip"


def inflate(zpath, off, keep_before=8 << 20, keep_after=8 << 20):
    """decompress the XZ stream at `off`, returning (bytes_before_hit, hit_index)."""
    z = zipfile.ZipFile(zpath)
    with z.open("payload.bin") as f:
        f.seek(off)
        dec = lzma.LZMADecompressor(format=lzma.FORMAT_XZ)
        buf = b""
        pre = 0                      # bytes discarded before `buf`
        while True:
            raw = f.read(1 << 22)
            if not raw:
                break
            try:
                out = dec.decompress(raw, 1 << 24)
            except lzma.LZMAError:
                break
            if out:
                buf += out
                i = buf.find(NEEDLE)
                if i >= 0:
                    lo = max(0, i - keep_before)
                    return buf[lo:], i - lo, pre + i
                if len(buf) > keep_before + (1 << 20):
                    d = len(buf) - keep_before
                    buf = buf[d:]
                    pre += d
            if dec.eof:
                break
    return None, -1, -1


for off in TARGETS:
    win, hit, abspos = inflate(Z, off)
    print("stream @%d: window %d bytes, needle at window+%d (stream +%d)"
          % (off, len(win) if win else 0, hit, abspos))
    if win is None:
        continue
    st = win.rfind(b"\x7fELF", 0, hit)
    while st >= 0:
        if win[st + 4] == 2 and win[st + 5] == 1:
            break
        st = win.rfind(b"\x7fELF", 0, st)
    print("  ELF magic at window+%d" % st)
    if st < 0:
        continue
    e_shoff, = struct.unpack_from("<Q", win, st + 0x28)
    e_shentsize, e_shnum = struct.unpack_from("<HH", win, st + 0x3a)
    e_shstrndx, = struct.unpack_from("<H", win, st + 0x3e)
    print("  e_shoff=%d e_shnum=%d e_shentsize=%d e_shstrndx=%d" % (e_shoff, e_shnum, e_shentsize, e_shstrndx))
    ident = win[st:st + 16]
    e_type, e_machine = struct.unpack_from("<HH", win, st + 16)
    print("  ident=%s e_type=%d e_machine=0x%x" % (ident.hex(), e_type, e_machine))
    end = e_shoff + e_shentsize * e_shnum
    print("  implied file size %d" % end)
    if st + end > len(win):
        print("  end beyond window (%d) - need bigger keep_after" % (st + end))
        continue
    blob = win[st:st + end]
    names = [n.decode() for n in
             (b"get_pcm2dsd_data", b"init_pcm2dsd", b"get_alltodsd_config")]
    print("  contains: %s" % {n: (n.encode() in blob) for n in names})
    os.makedirs("vendor_pull/re/versions", exist_ok=True)
    out = "vendor_pull/re/versions/cand-%d.so" % off
    open(out, "wb").write(blob)
    cur = open("vendor_pull/lib64/libfiioaudio.so", "rb").read()
    print("  wrote %s (%d bytes); identical to current: %s"
          % (out, len(blob), blob == cur))