"""DSF checker fault-injection + cross-block state tests.

Part 1: deliberately damage a valid DSF six ways and confirm the checker
        reports the RIGHT KIND of failure (container vs payload).  A checker
        that cannot fail is not a checker.
Part 2: a multi-block conversion must still match the one-shot reference
        (the framing contract from REVERSE_ENGINEERING.md sec. 69: state is
        in the handle, so N calls == 1 call).

Both parts use the channel-planar payload contract from tools/dsf_check.py.
"""
import os
import shutil
import struct
import sys

sys.path.insert(0, r"H:\ALL_TO_DSD\tools")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import parse_dsf
import refchain as R
import dsf_check as D

BLOCK = 4096
T = D.T


def verify(path, ref, ch):
    return D.verify(path, ref, ch)


def damage(src, dst, kind):
    d = bytearray(open(src, "rb").read())
    if kind == "swap_data_byte":
        d[92 + 5] ^= 0xFF
    elif kind == "header_field":
        struct.pack_into("<I", d, 52, 7)          # channel_num = 7
    elif kind == "truncate_1":
        d = d[:-1]
    elif kind == "insert_1":
        d = d[:92] + b"\x00" + d[92:]
    elif kind == "swap_LR":
        # a real L/R swap: de-interleave the channel-planar blocks, swap the
        # two channel byte streams, re-interleave into planar blocks again
        body = bytes(d[92:])
        blocks = [body[i:i + BLOCK] for i in range(0, len(body), BLOCK)]
        per_ch = len(blocks) // 2
        ch0 = b"".join(blocks[:per_ch])
        ch1 = b"".join(blocks[per_ch:per_ch * 2])
        d = d[:92] + ch1 + ch0
    else:
        raise ValueError(kind)
    open(dst, "wb").write(bytes(d))


if __name__ == "__main__":
    print("=== Part 1: checker fault injection (stereo, planar) ===")
    res = D.convert("fi_stereo", 256, 2, 0)
    ref = R.reference_packed(res["pcm0"], res["pcm1"], 0)
    good = os.path.join(T, "fi_good.dsf")
    shutil.copy(res["path"], good)

    cok, pok, det = verify(good, ref, 2)
    print("  %-20s container=%-5s payload=%-5s  (must be both True)"
          % ("unmodified", cok, pok))
    allok = cok and pok

    EXPECT = {
        "swap_data_byte":   (True, False),
        "header_field":     (False, True),
        "truncate_1":       (False, None),
        "insert_1":         (False, None),
        "swap_LR":          (True, False),
    }
    for kind, (want_c, want_p) in EXPECT.items():
        dst = os.path.join(T, "fi_%s.dsf" % kind)
        damage(good, dst, kind)
        try:
            c, p, d = verify(dst, ref, 2)
        except Exception as e:
            c, p, d = False, False, {"error": str(e)}
        ok = (c == want_c) and ((want_p is None) or (p == want_p))
        note = d.get("error") or ""
        if d.get("container_bad"):
            note = "container: %s" % d["container_bad"][0]
        elif d.get("payload_bad"):
            note = "payload: %s" % d["payload_bad"][0]
        print("  %-20s container=%-5s payload=%-5s  expect c=%-5s p=%-5s  %s  %s"
              % (kind, c, p, want_c, want_p,
                 "OK" if ok else "*** WRONG CLASSIFICATION ***", note))
        allok &= ok

    print("\n=== Part 2: multi-block single conversion (cross-block state) ===")
    for nframes, ch, tag in ((3000, 2, "2ch"), (3000, 1, "1ch")):
        r = D.convert("mb_%s" % tag, nframes, ch, 0)
        ref = R.reference_packed(r["pcm0"], r["pcm1"], 0)
        f = r["dsf"]
        c, p, d = verify(r["path"], ref, ch)
        print("  %s  %d frames -> %d resampled samples, %d planar blocks of %d"
              % (tag, nframes, len(r["pcm0"]), f["data_blocks"], BLOCK))
        print("     container=%s payload=%s  reference=%d bytes  mismatches=%s  sha=%s"
              % (c, p, len(ref), d.get("mismatches"), d.get("sha_equal")))
        allok &= c and p

    print()
    print("DSF CHECKER SELF-TEST: %s" % ("PASS" if allok else "*** FAIL ***"))
    sys.exit(0 if allok else 1)