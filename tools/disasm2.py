import sys, os, struct
from elftools.elf.elffile import ELFFile
from capstone import *
from capstone.arm64 import *

path = sys.argv[1]
args = sys.argv[2:]
N = 0x1000

f = open(path, 'rb')
data = f.read()
elf = ELFFile(f)
symtab = elf.get_section_by_name('.dynsym')
syms = {}
rev = {}
for s in symtab.iter_symbols():
    if not s.name:
        continue
    if s['st_shndx'] != 'SHN_UNDEF':
        syms.setdefault(s.name, s['st_value'])
        rev.setdefault(s['st_value'], s.name)

segments = [s for s in elf.iter_segments() if s['p_type'] == 'PT_LOAD']

def read_at(vaddr, size):
    for seg in segments:
        if seg['p_vaddr'] <= vaddr < seg['p_vaddr'] + seg['p_filesz']:
            base = seg['p_vaddr']
            d = seg.data()
            o = vaddr - base
            return d[o:o + size]
    return b''

def cstr(vaddr):
    d = read_at(vaddr, 256)
    if not d:
        return None
    e = d.find(b'\x00')
    if e < 0:
        return None
    try:
        t = d[:e].decode('utf-8')
    except Exception:
        return None
    if not t:
        return None
    if all(32 <= ord(c) < 127 or c in '\n\t' for c in t):
        return t
    return None

md = Cs(CS_ARCH_ARM64, CS_MODE_LITTLE_ENDIAN)
md.detail = True

def disas(start, size):
    code = read_at(start, size)
    lines = []
    pend = {}
    for ins in md.disasm(code, start):
        note = ''
        if ins.mnemonic in ('b', 'bl') and ins.operands and ins.operands[0].type == ARM64_OP_IMM:
            t = ins.operands[0].imm
            note = '  ; %s' % rev.get(t, hex(t))
        if ins.mnemonic == 'adrp':
            if ins.operands[0].type == ARM64_OP_REG:
                pend[ins.op_str.split(',')[0].strip()] = ins.operands[1].imm
        elif ins.mnemonic == 'add' and len(ins.operands) == 3 and ins.operands[-1].type == ARM64_OP_IMM:
            rd = ins.op_str.split(',')[0].strip()
            if rd in pend:
                tgt = pend.pop(rd) + ins.operands[-1].imm
                s = cstr(tgt)
                if s:
                    note = '  ; "%s"' % s
                else:
                    note = '  ; %s%s' % (hex(tgt), ' <'+rev[tgt]+'>' if tgt in rev else '')
        elif ins.mnemonic == 'ldr' and len(ins.operands) >= 2:
            rn = ins.op_str.split('[')[1].split(',')[0].strip()
            if rn in pend:
                try:
                    imm = int(ins.op_str.split('#')[-1].rstrip(']'), 0)
                except Exception:
                    imm = 0
                tgt = pend.pop(rn) + imm
                note = '  ; %s' % rev.get(tgt, hex(tgt))
        lines.append('  %08x  %-8s %-34s%s' % (ins.address, ins.mnemonic, ins.op_str, note))
    return lines

for a in args:
    if a.startswith('0x') or a.startswith('@'):
        v = int(a.lstrip('@'), 16)
        print('=== @%s ===' % hex(v))
        print('\n'.join(disas(v, N)))
    else:
        v = syms[a]
        nxt = [x for x in syms.values() if x > v]
        size = (min(nxt) - v) if nxt else 0x200
        print('=== %s @ %s size~%d ===' % (a, hex(v), size))
        print('\n'.join(disas(v, min(size, N))))
    print()
