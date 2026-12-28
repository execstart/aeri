#!/usr/bin/env python3
"""Fails when the program needs a library or a symbol that the sysroot doesn't have.

usage: check-binary.py <program> <sysroot>
"""
import pathlib, re, subprocess, sys


def readelf(*args):
    return subprocess.run(["readelf", "-W", *args], capture_output=True, text=True, check=True).stdout


def symbols(f, undefined):
    found = {}
    for line in readelf("--dyn-syms", f).splitlines():
        p = line.split()
        if len(p) >= 8 and p[0].endswith(":") and (p[6] == "UND") == undefined:
            found[p[7].split("@")[0]] = p[4]
    return found


def needed(f):
    return re.findall(r"NEEDED.*\[(.*)\]", readelf("-d", f))


def main(program, root):
    if "FreeBSD" not in readelf("-h", program):
        sys.exit("::error::not a FreeBSD program")
    have, missing = set(), []
    for lib in needed(program):
        path = next((p for d in ("lib", "usr/lib", "usr/local/lib") if (p := pathlib.Path(root, d, lib)).exists()), None)
        if path is None:
            missing.append(lib)
        else:
            have |= symbols(path, False).keys()
    want = symbols(program, True)
    unresolved = [s for s, bind in want.items() if bind == "GLOBAL" and s and s not in have]
    print(f"{len(needed(program))} libraries, {len(want)} symbols; missing libraries: {missing}; unresolved: {unresolved[:20]}")
    if missing or unresolved:
        sys.exit("::error::the program wouldn't start on FreeBSD")


main(*sys.argv[1:])
