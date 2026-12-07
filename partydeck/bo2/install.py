#!/usr/bin/env python3
"""BO2, BO1 and WaW (Plutonium LAN) joining for this machine's PartyDeck handlers; partydeck.sh then copies them to the deck.

BO2 can't join another instance from its menus (its LAN server browser crashes), and BO1's join is a console
"connect", and WaW's too, so the handlers make the other instances connect when one starts a match. The handler runs partydeck.bat,
which starts partydeck-autojoin.sh on the Linux side (Wine's start.exe /unix) beside the game: it finds a match
starting, and the host's port, in the other instances' console logs (+set logfile 2), and writes the connect into this
instance's players/partydeck_connect.cfg for a moment; partydeck_join.cfg execs that twice a second. All in the
handler, so the published .pd2s need nothing else. The BO2-only MIN PLAYERS cfg is a no-op in BO1. Idempotent.
"""
import contextlib, glob, json, os, shutil

here = os.path.dirname(os.path.abspath(__file__))
handlers = os.path.expanduser("~/.local/share/partydeck/handlers")
for h, st in (("CoD BO2 Zombies", "plutonium/storage/t6"), ("CoD BO2 MP", "plutonium/storage/t6"),
              ("CoD BO1 Zombies", "Plutonium/storage/t5"), ("CoD WaW Zombies", "Plutonium/storage/t4")):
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
    # GAME OVER stays up until a player picks RESTART (A) or MENU (X), like the BO3 handler's end screen
    if h == "CoD BO2 Zombies":
        shutil.copy(os.path.join(here, "partydeck_endgame_t6.gsc"), os.path.join(t6, "raw/scripts/zm/partydeck_endgame.gsc"))
    if h == "CoD BO1 Zombies":
        os.makedirs(os.path.join(t6, "raw/scripts/sp"), exist_ok=True)
        shutil.copy(os.path.join(here, "partydeck_endgame_t5.gsc"), os.path.join(t6, "raw/scripts/sp/partydeck_endgame.gsc"))
    if h in ("CoD BO1 Zombies", "CoD WaW Zombies"):  # stops the join loop in matches (it held every button bind), allows hot join
        os.makedirs(os.path.join(t6, "raw/scripts/sp"), exist_ok=True)
        gsc = "partydeck_join_t5.gsc" if h == "CoD BO1 Zombies" else "partydeck_join_t4.gsc"
        shutil.copy(os.path.join(here, gsc), os.path.join(t6, "raw/scripts/sp/partydeck_join.gsc"))
    # A profile's main/ made before the handler overlay had one is opaque (marker xattr or whiteout file) and would
    # hide the defaults: un-opaque it (the partydeck.sh copy does the same on the deck)
    for m in glob.glob(os.path.join(os.path.dirname(handlers), "profiles/*/gamesaves", h, st, "main")):
        with contextlib.suppress(OSError):
            os.removexattr(m, "user.fuseoverlayfs.opaque")
        with contextlib.suppress(FileNotFoundError):
            os.remove(os.path.join(m, ".wh..wh..opq"))
    pdir = st.split("/")[0]  # Plutonium (BO1, WaW) / plutonium (BO2)
    for name in ("partydeck.bat", "partydeck-autojoin.sh"):
        shutil.copy(os.path.join(here, name), os.path.join(handlers, h, "overlay", pdir, name))
    p = os.path.join(handlers, h, "handler.json")
    d = json.load(open(p))
    d["exec"] = pdir + "/partydeck.bat"
    args = d["args"].split()
    if "logfile" not in args:
        args[args.index("-lan") + 1:args.index("-lan") + 1] = ["+set", "logfile", "2"]
    if "plutonium_branding" not in args:  # Plutonium's logo; the faint "Plutonium T6" corner text has no setting
        args[args.index("-lan") + 1:args.index("-lan") + 1] = ["+set", "plutonium_branding", "0"]
    # 120 fps cap and no vsync: on the 240 Hz desktop vsync held games at 40 fps (BO3); the Deck's gamescope caps at its own rate
    for k, v in (("com_maxfps", "120"), ("r_vsync", "0")):
        i = next((i for i, a in enumerate(args) if a in (k, "+" + k)), None)
        if i is None:
            args[args.index("-lan") + 1:args.index("-lan") + 1] = ["+set", k, v]
        else:
            args[i + 1] = v
    if "partydeck_join.cfg" not in args:
        args += ["+exec", "partydeck_join.cfg"]
    d["args"] = " ".join(args)
    with open(p, "w") as f:
        json.dump(d, f, indent=2)
        f.write("\n")
    print(h + ": " + d["args"])
