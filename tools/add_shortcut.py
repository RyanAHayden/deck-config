#!/usr/bin/env python3
"""add_shortcut.py IN OUT APPNAME EXE STARTDIR GRIDDIR [LAUNCHOPTS]
Append a non-Steam shortcut to a binary shortcuts.vdf (no-op if APPNAME exists).
Prints the unsigned appid used for grid art names."""
import re, struct, sys, zlib

src, dst, name, exe, start, grid = sys.argv[1:7]
opts = sys.argv[7] if len(sys.argv) > 7 else ""
d = open(src, "rb").read()
# match the file's key style (deck: appname/exe, desktop: AppName/Exe)
AN, EX = (b"AppName", b"Exe") if b"\x01AppName\0" in d else (b"appname", b"exe")


def appid(exe, name):
    return zlib.crc32((exe + name).encode()) | 0x80000000



s = lambda k, v: b"\x01" + k.encode() + b"\0" + v.encode() + b"\0"
i = lambda k, v: b"\x02" + k.encode() + b"\0" + struct.pack("<i", v)

exe_q = exe if exe.startswith('"') else f'"{exe}"'  # pre-quoted = exe with args (EmuDeck style)
aid = appid(exe_q, name)
if b"\x01" + AN + b"\0" + name.encode() + b"\0" in d:
    print("exists", aid)
    sys.exit(0)
# ponytail: Steam's stored appid is authoritative (newer clients don't use the crc); just avoid collisions
assert struct.pack("<i", aid - (1 << 32)) not in d, "appid collision"
assert d.endswith(b"\x08\x08"), "unexpected vdf tail"
idx = max(int(m) for m in re.findall(rb"\x00(\d+)\x00\x02appid", d)) + 1
entry = (b"\x00" + str(idx).encode() + b"\0"
         + i("appid", aid - (1 << 32)) + s(AN.decode(), name) + s(EX.decode(), exe_q) + s("StartDir", start)
         + s("icon", f"{grid}/{aid}_icon.png") + s("ShortcutPath", "") + s("LaunchOptions", opts)
         + i("IsHidden", 0) + i("AllowDesktopConfig", 1) + i("AllowOverlay", 1) + i("OpenVR", 0)
         + i("Devkit", 0) + s("DevkitGameID", "") + i("DevkitOverrideAppID", 0) + i("LastPlayTime", 0)
         + s("FlatpakAppID", "") + s("sortas", "") + b"\x00tags\0\x08" + b"\x08")
open(dst, "wb").write(d[:-2] + entry + b"\x08\x08")
print("added", aid)
