"""Backward data-flow for w25 (which becomes x2 at 0x13044) and the caller's
upstream context.

0x13038 is reached only from 0x12ea8 (b.ne).  So the reaching definition of w25
at 0x13038 is whatever last executed before that branch on the taken path.
Find every instruction in .text that WRITES w25/x25, plus the function entry of
the block containing 0x1305c, so the search can be narrowed properly.
"""
import io
import re
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

ASM = r"H:\ALL_TO_DSD\vendor_pull\text.asm"
TARGET = 0x13038
CALL = 0x1305c

lines = []
for l in io.open(ASM, encoding="utf-8", errors="replace"):
    a = l[:8].strip()
    if len(a) == 8 and all(c in "0123456789abcdef" for c in a):
        lines.append((int(a, 16), l.rstrip()))

# instructions that WRITE w25 / x25 (destination is the first operand)
WRITE = re.compile(
    r"^(?:[0-9a-f]{8}\s+)?"
    r"(mov|movz|movk|mvn|ldr|ldur|ldrb|ldrh|ldrsw|ldrsb|ldrsh|ldp|ldur|"
    r"add|adds|sub|subs|and|ands|orr|orn|eor|eon|lsl|lsr|asr|ror|madd|msub|"
    r"smull|umull|sdiv|udiv|mneg|neg|csel|csinc|csinv|csneg|extr|ubfx|sbfx)"
    r"\s+w25\b|"
    r"^(?:[0-9a-f]{8}\s+)?"
    r"(mov|movz|movk|mvn|ldr|ldur|add|adds|sub|subs|and|orr|eor|lsl|lsr|asr|"
    r"madd|msub|smull|umull|sdiv|udiv|csel|csinc|mov)\s+x25\b")

w25 = [(a, l) for a, l in lines if WRITE.match(l.split(None, 1)[1] if len(l.split(None, 1)) > 1 else l)]
print("instructions writing w25/x25 in .text: %d" % len(w25))
print()
print("--- those with address < 0x1305c (candidates for the reaching def)")
for a, l in w25:
    if a < CALL:
        print("  0x%06x  %s" % (a, l[:118]))

print()
print("--- the block that contains the call, and its predecessors")
for a, l in lines:
    if re.search(r"#0x%x\b" % TARGET, l) and re.match(r"^[0-9a-f]{8}\s+b", l):
        print("  pred of 0x13038: 0x%06x  %s" % (a, l[:110]))

# look for the prologue of the enclosing function: scan back for paciasp /
# stp x29,x30 and print the window
print()
print("--- 0x13038-0x13060 verbatim (what actually feeds the call)")
for a, l in lines:
    if 0x13038 <= a <= 0x13060:
        print("  " + l[:118])