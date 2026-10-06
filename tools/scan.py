import sys, re, struct
from elftools.elf.elffile import ELFFile
from capstone import *
from capstone.arm64 import *

path = sys.argv[1]
lo = int(sys.argv[2], 0)
hi = int(sys.argv[3], 0)

f = open(path, 'rb')
elf = ELFFile(f)
symtab = elf.get_section_by_name('.dynsym')
syms = {}
rev = {}
for s in symtab.iter_symbols():
    if s.name and s['st_shndx'] != 'SHN_UNDEF':
        syms.setdefault(s.name, s['st_value'])
        rev.setdefault(s['st_value'], s.name)

text = elf.get_section_by_name('.text')
code = text.data()
base = text['sh_addr']

md = Cs(CS_ARCH_ARM64, CS_MODE_LITTLE_ENDIAN)
md.detail = True

hits = []
for ins in md.disasm(code, base):
    if not (lo <= ins.address < hi):
        continue
    txt = ins.mnemonic + ' ' + ins.op_str
    if re.search(r'#0x(143|90|98|a0|a8|b0|b8|210|218|220|228|230|238)\b', ins.op_str):
        hits.append((ins.address, txt, rev.get(ins.address, '')))

# group consecutive
prev = None
for a, t, n in hits:
    gap = '' if prev is None or a - prev < 0x80 else '  ----'
    print('%08x  %-40s %s%s' % (a, t, n, gap))
    prev = a
