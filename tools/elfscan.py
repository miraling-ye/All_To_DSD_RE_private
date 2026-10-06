import sys, re, os
from elftools.elf.elffile import ELFFile

pat = re.compile(r'dsd|d2p|p2d|all2dsd|all.?to.?dsd|shap|dither|noise|upsam|oversam|pcm', re.I)

def dump(path, mode):
    with open(path, 'rb') as f:
        elf = ELFFile(f)
        if mode in ('str', 'both'):
            print('=== .dynstr strings in', os.path.basename(path), '===')
            seen = set()
            for sec in elf.iter_sections():
                if sec['sh_type'] in ('SHT_STRTAB',):
                    data = sec.data()
                    for s in data.split(b'\x00'):
                        if len(s) >= 4:
                            try:
                                t = s.decode('utf-8', 'ignore')
                            except Exception:
                                continue
                            if pat.search(t) and t not in seen:
                                seen.add(t)
                                print('  [str]', t)
        if mode in ('sym', 'both'):
            print('=== dynsym matching in', os.path.basename(path), '===')
            for secname in ('.dynsym', '.symtab'):
                sec = elf.get_section_by_name(secname)
                if not sec:
                    continue
                for sym in sec.iter_symbols():
                    n = sym.name
                    if n and pat.search(n):
                        print('  [%s] %-8s %-8s %s' % (secname, hex(sym['st_value']), sym['st_info']['type'], n))

for p in sys.argv[1:]:
    dump(p, 'both')
    print()
