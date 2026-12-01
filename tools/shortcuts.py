#!/usr/bin/env python3
"""Dump Steam's binary shortcuts.vdf as JSON (stdin -> stdout). Run on the deck by pull.sh."""
import json, struct, sys
d = sys.stdin.buffer.read()

def rs(i):
    j = d.index(b"\0", i)
    return d[i:j].decode("utf8", "replace"), j + 1

def parse(i):
    o = {}
    while True:
        t = d[i]; i += 1
        if t == 8:
            return o, i
        k, i = rs(i)
        if t == 0: v, i = parse(i)
        elif t == 1: v, i = rs(i)
        elif t == 2: v = struct.unpack_from("<i", d, i)[0]; i += 4
        else: raise ValueError("unknown vdf type %d" % t)
        o[k] = v

o, _ = parse(0)
keep = ("appname", "exe", "StartDir", "LaunchOptions", "icon")
out = [dict(appid=s["appid"] & 0xffffffff, **{k: s.get(k, "") for k in keep}) for s in o["shortcuts"].values()]
json.dump(out, sys.stdout, indent=1, ensure_ascii=False)
