#!/usr/bin/env python3
"""BO2 (Plutonium LAN) joining for this machine's PartyDeck handlers (ZM and MP); partydeck.sh then copies them to the deck.

BO2 can't join another instance from its menus (its LAN server browser crashes), so partydeck-launch makes the other
instances connect when one starts a match: each instance runs partydeck_join.cfg, which execs partydeck_connect.cfg
twice a second, and the launcher writes the connect into that instance's players/ copy for a moment. It finds the
match starting, and the host's port, in the console log (+set logfile 2). Idempotent.
"""
import json, os, shutil

here = os.path.dirname(os.path.abspath(__file__))
handlers = os.path.expanduser("~/.local/share/partydeck/handlers")
for h in ("CoD BO2 Zombies Plutonium", "CoD BO2 MP Plutonium"):
    t6 = os.path.join(handlers, h, "overlay/plutonium/storage/t6")
    if not os.path.isdir(t6):
        continue
    # raw/ is searched first; main/ last, so the launcher's players/ copy wins over the empty default
    for name, sub in (("partydeck_join.cfg", "raw"), ("partydeck_connect.cfg", "main"), ("partydeck_players.cfg", "main")):
        os.makedirs(os.path.join(t6, sub), exist_ok=True)
        shutil.copy(os.path.join(here, name), os.path.join(t6, sub, name))
    if "Zombies" in h:  # the host spawns players who join during round 1 instead of leaving them watching
        os.makedirs(os.path.join(t6, "raw/scripts/zm"), exist_ok=True)
        shutil.copy(os.path.join(here, "partydeck_latejoin.gsc"), os.path.join(t6, "raw/scripts/zm/partydeck_latejoin.gsc"))
    p = os.path.join(handlers, h, "handler.json")
    d = json.load(open(p))
    args = d["args"].split()
    if "logfile" not in args:
        args[args.index("-lan") + 1:args.index("-lan") + 1] = ["+set", "logfile", "2"]
    if "partydeck_join.cfg" not in args:
        args += ["+exec", "partydeck_join.cfg"]
    d["args"] = " ".join(args)
    with open(p, "w") as f:
        json.dump(d, f, indent=2)
        f.write("\n")
    print(h + ": " + d["args"])
