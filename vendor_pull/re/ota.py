import struct
import sys
import zipfile

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

TYPES = {0: "REPLACE", 1: "REPLACE_BZ", 8: "REPLACE_XZ", 2: "MOVE", 3: "BSDIFF",
         4: "SOURCE_COPY", 5: "ZERO", 6: "DISCARD", 9: "BROTLI_BSDIFF",
         10: "ZUCCHINI_BSDIFF", 11: "PUFFDIFF_BSDIFF"}


class R:
    def __init__(s, b):
        s.b = b
        s.i = 0

    def varint(s):
        r = 0
        sh = 0
        while True:
            if s.i >= len(s.b):
                raise EOFError
            c = s.b[s.i]
            s.i += 1
            r |= (c & 0x7F) << sh
            if not c & 0x80:
                return r
            sh += 7

    def field(s):
        k = s.varint()
        fn, wt = k >> 3, k & 7
        if fn == 0:
            raise ValueError("field 0")
        if wt == 0:
            return fn, wt, s.varint()
        if wt == 2:
            ln = s.varint()
            v = s.b[s.i:s.i + ln]
            if len(v) != ln:
                raise EOFError
            s.i += ln
            return fn, wt, v
        if wt == 5:
            v = s.b[s.i:s.i + 4]; s.i += 4
            return fn, wt, v
        if wt == 1:
            v = s.b[s.i:s.i + 8]; s.i += 8
            return fn, wt, v
        raise ValueError("wt %d" % wt)


def extents(b):
    out = []
    r = R(b)
    while r.i < len(b):
        fn, wt, v = r.field()
        if fn == 1:
            out.append(("start", v))
        elif fn == 2:
            out.append(("blocks", v))
    return out


def op(b):
    o = {"src": [], "dst": []}
    r = R(b)
    while r.i < len(b):
        fn, wt, v = r.field()
        if fn == 1:
            o["type"] = v
        elif fn == 2:
            o["data_offset"] = v
        elif fn == 3:
            o["data_length"] = v
        elif fn == 4:
            o["src"].append(extents(v))
        elif fn == 5:
            o["src_length"] = v
        elif fn == 6:
            o["dst"].append(extents(v))
        elif fn == 7:
            o["dst_length"] = v
        elif fn == 8:
            o["sha"] = v[:8].hex()
    return o


def hdr(f):
    f.seek(0)
    assert f.read(4) == b"CrAU"
    ver, msz = struct.unpack(">QQ", f.read(16))
    msig, = struct.unpack(">I", f.read(4))
    return ver, msz, msig


def parse(zpath, label):
    print("=" * 100)
    print(label)
    z = zipfile.ZipFile(zpath)
    with z.open("payload.bin") as f:
        ver, msz, msig = hdr(f)
        print("  version %d  manifest_size %d  metadata_signature_size %d" % (ver, msz, msig))
        mb = f.read(msz)
        data_start = f.tell() + msig
    print("  data starts at %d   (manifest+sig consumed %d bytes)" % (data_start, len(mb)))
    r = R(mb)
    parts = []
    nops = 0
    try:
        while r.i < len(mb):
            fn, wt, v = r.field()
            if fn == 1:
                nops += 1
            elif fn == 2:
                name = None
                pops = []
                rr = R(v)
                while rr.i < len(v):
                    f2, w2, v2 = rr.field()
                    if f2 == 1:
                        name = v2.decode("utf8", "replace")
                    elif f2 == 2:
                        pops.append(op(v2))
                parts.append((name, pops))
            else:
                pass
    except Exception as e:
        print("  parse stopped at %d/%d : %r" % (r.i, len(mb), e))
    print("  install_operations=%d  partitions=%d" % (nops, len(parts)))
    for name, pops in parts:
        cnt = {}
        for o in pops:
            t = TYPES.get(o.get("type", -1), "?%s" % o.get("type"))
            cnt[t] = cnt.get(t, 0) + 1
        print("   %-22s %-6d %s" % (name, len(pops), cnt))
    return parts, data_start


if __name__ == "__main__":
    for z, lab in (("JM21-update-1.0.8.zip", "1.0.8 FULL"),
                   ("JM21-ota-1.1.0.zip", "1.1.0 DIFFERENTIAL"),
                   ("JM21-update-1.1.1/payload.bin", "1.1.1 (raw file)")):
        try:
            if z.endswith("payload.bin"):
                print("=" * 100)
                print("1.1.1 (raw payload.bin on disk)")
                with open(z, "rb") as f:
                    ver, msz, msig = hdr(f)
                    print("  version %d manifest_size %d sig %d" % (ver, msz, msig))
                continue
            parse(z, lab)
        except FileNotFoundError:
            print("missing", z)