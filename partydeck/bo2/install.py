#!/usr/bin/env python3
"""BO2 and BO1 (Plutonium LAN) joining for this machine's PartyDeck handlers; partydeck.sh then copies them to the deck.

BO2 can't join another instance from its menus (its LAN server browser crashes), so partydeck-launch makes the other
instances connect when one starts a match: each instance runs partydeck_join.cfg, which execs partydeck_connect.cfg
twice a second, and the launcher writes the connect into that instance's players/ copy for a moment. It finds the
match starting, and the host's port, in the console log (+set logfile 2). BO1 has the same problem (its join is a
console "connect") and gets the same cfgs; the BO2-only MIN PLAYERS cfg is a no-op there. Idempotent.
"""
import contextlib, glob, json, os, shutil

here = os.path.dirname(os.path.abspath(__file__))
handlers = os.path.expanduser("~/.local/share/partydeck/handlers")
for h, st in (("CoD BO2 Zombies", "plutonium/storage/t6"), ("CoD BO2 MP", "plutonium/storage/t6"),
              ("CoD BO1 Zombies", "Plutonium/storage/t5")):
    t6 = os.path.join(handlers, h, "overlay", st)
    if not os.path.isdir(t6):
        continue
    # raw/ is searched first; main/ last, so the launcher's players/ copy wins over the empty default
    for name, sub in (("partydeck_join.cfg", "raw"), ("partydeck_connect.cfg", "main"), ("partydeck_players.cfg", "main")):
        os.makedirs(os.path.join(t6, sub), exist_ok=True)
        shutil.copy(os.path.join(here, name), os.path.join(t6, sub, name))
    if h == "CoD BO2 Zombies":  # the host spawns players who join during round 1 instead of leaving them watching
        os.makedirs(os.path.join(t6, "raw/scripts/zm"), exist_ok=True)
        shutil.copy(os.path.join(here, "partydeck_latejoin.gsc"), os.path.join(t6, "raw/scripts/zm/partydeck_latejoin.gsc"))
    # A profile's main/ made before the handler overlay had one is opaque (marker xattr or whiteout file) and would
    # hide the defaults: un-opaque it (the partydeck.sh copy does the same on the deck)
    for m in glob.glob(os.path.join(os.path.dirname(handlers), "profiles/*/gamesaves", h, st, "main")):
        with contextlib.suppress(OSError):
            os.removexattr(m, "user.fuseoverlayfs.opaque")
        with contextlib.suppress(FileNotFoundError):
            os.remove(os.path.join(m, ".wh..wh..opq"))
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
