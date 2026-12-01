#!/usr/bin/env python3
"""pads8.py QT_CONFIG: clone player_0's Steam-virtual-pad mapping to players 1-7 (port N), all connected."""
import re, shutil, sys
p = sys.argv[1]
shutil.copy(p, p + ".bak-pads")
lines = open(p).read().splitlines()
src = {l.split("=", 1)[0][len("player_0_"):]: l.split("=", 1)[1] for l in lines if l.startswith("player_0_")}
assert "guid:03000000de280000ff11000001000000" in src["button_a"], src["button_a"]
out = []
for l in lines:
    m = re.match(r"player_([0-7])_(.+?)=", l)
    if m and m.group(2) == "connected\\default":
        l = f"player_{m.group(1)}_connected\\default=false"
    elif m and m.group(1) != "0" and m.group(2) in src:
        n = int(m.group(1))
        l = f"player_{n}_{m.group(2)}=" + src[m.group(2)].replace("port:0,", f"port:{n},")
    out.append(l)
open(p, "w").write("\n".join(out) + "\n")
print([l for l in out if re.match(r"player_[0-7]_(connected|button_a)=", l)])
