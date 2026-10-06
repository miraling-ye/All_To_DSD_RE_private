#!/usr/bin/env python
# Read-only diagnostic: find which imported entry point is missing.
# Cross-checks a PE's imports against the exports of its dependency DLLs.
#
# Usage:  python tools/find_missing_entry.py [path\to\exe]
import os
import re
import subprocess
import sys

SEARCH_DIRS = [
    r"C:\msys64\mingw64\bin",
    r"C:\msys64\mingw64\lib\gcc\x86_64-w64-mingw32\15.2.0",
    r"C:\Windows\System32",
    r"C:\Windows\SysWOW64",
]

DEFAULT_TARGET = (r"C:\msys64\mingw64\lib\gcc"
                  r"\x86_64-w64-mingw32\15.2.0\cc1plus.exe")

IMPORT_SYM = re.compile(r"^\s*([0-9a-f]+)\s+(<none>|\d+)\s+([0-9a-f]+)\s+(\S+)\s*$")
EXPORT_SYM = re.compile(r"^\s*\[\s*\d+\]\s*\+base\[\s*\d+\]\s+[0-9a-f]+\s+(\S+)\s*$")


def objdump(path):
    r = subprocess.run(["objdump", "-p", path], capture_output=True,
                       text=True, errors="replace")
    return r.stdout or ""


def imports_of(exe):
    """-> {dll_lower: [symbol, ...]}"""
    result, cur = {}, None
    for line in objdump(exe).splitlines():
        m = re.search(r"DLL Name:\s*(\S+)", line)
        if m:
            cur = m.group(1).lower()
            result.setdefault(cur, [])
            continue
        if cur is None or line.lstrip().startswith("vma:"):
            continue
        m = IMPORT_SYM.match(line)
        if m:
            result[cur].append(m.group(4))
    return result


def exports_of(dll):
    """-> set(symbol)"""
    names = set()
    for line in objdump(dll).splitlines():
        m = EXPORT_SYM.match(line)
        if m:
            names.add(m.group(1))
    return names


def find_dll(name):
    for d in SEARCH_DIRS:
        p = os.path.join(d, name)
        if os.path.exists(p):
            return p
    return None


def main():
    target = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_TARGET
    imps = imports_of(target)
    if not imps:
        print("ERROR: parsed 0 imports from %s" % target)
        sys.exit(2)

    print("=== %s ===" % target)
    print("%-24s %s" % ("DLL", "result"))
    print("-" * 62)

    total = 0
    for dll, syms in sorted(imps.items()):
        path = find_dll(dll)
        if path is None:
            print("%-24s !! DLL NOT FOUND in any search dir" % dll)
            total += 1
            continue
        exps = exports_of(path)
        if not exps:
            print("%-24s ?? exports unparsed (%d imports)" % (dll, len(syms)))
            continue
        miss = sorted(set(syms) - exps)
        if miss:
            total += len(miss)
            print("%-24s MISSING %d of %d:" % (dll, len(miss), len(syms)))
            for m in miss:
                print("        - %s" % m)
        else:
            print("%-24s ok (%d/%d resolved)" % (dll, len(syms), len(syms)))

    print("-" * 62)
    print("TOTAL MISSING ENTRY POINTS: %d" % total)


if __name__ == "__main__":
    main()