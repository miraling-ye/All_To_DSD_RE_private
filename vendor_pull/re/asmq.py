# -*- coding: utf-8 -*-
"""Query helper for vendor_pull/text.asm."""
import io
import re
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
P = r"H:\ALL_TO_DSD\vendor_pull\text.asm"
_L = io.open(P, encoding="utf-8", errors="replace").read().split("\n")
INS = []
for ln in _L:
    m = re.match(r"^([0-9a-f]{8})\s+(\S+)\s*(.*)$", ln)
    if m:
        INS.append((int(m.group(1), 16), m.group(2), m.group(3).strip()))
INS.sort()
ADDR = [a for a, _, _ in INS]


def show(lo, hi, label=""):
    if label:
        print("--- %s" % label)
    for a, op, arg in INS:
        if lo <= a <= hi:
            print("  %08x  %-8s %s" % (a, op, arg))


def around(addr, before=24, after=24):
    show(addr - before * 4, addr + after * 4)


def grep(rx, label=""):
    r = re.compile(rx)
    if label:
        print("--- %s   [%s]" % (label, rx))
    n = 0
    for a, op, arg in INS:
        if r.search(op + " " + arg):
            print("  %08x  %-8s %s" % (a, op, arg))
            n += 1
    print("  (%d hits)" % n)
    return n


def find_reg_set_w(lo, hi, reg):
    """instructions in [lo,hi] whose destination is reg"""
    r = re.compile(r"^%s$" % reg)
    out = []
    for a, op, arg in INS:
        if lo <= a <= hi:
            m = re.match(r"^(\S+)", arg)
            if m and r.match(m.group(1)):
                out.append((a, op, arg))
    return out


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "help"
    if cmd == "show":
        show(int(sys.argv[2], 16), int(sys.argv[3], 16))
    elif cmd == "around":
        around(int(sys.argv[2], 16),
               int(sys.argv[3]) if len(sys.argv) > 3 else 24)
    elif cmd == "grep":
        grep(sys.argv[2])