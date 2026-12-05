#!/usr/bin/env python3
"""fix_handlers.py LIBRARY — point the PartyDeck CoD handlers at <library>/steamapps/common/<game>, using whichever of
LIBRARY (SD card) and the internal library actually holds the game (has zone/: the other may be a stub). BO3 also gets
/tmp/pd/boiii.exe (the desktop's) in its game dir: the handler runs the game dir's boiii.exe, no overlay copy."""
import json, pathlib, shutil, sys
libs = [pathlib.Path(sys.argv[1]), pathlib.Path.home() / ".local/share/Steam"]
games = {"BO2": "Call of Duty Black Ops II", "BO1": "Call of Duty Black Ops", "WaW": "Call of Duty World at War",
         "BO3": "Call of Duty Black Ops III"}
boiii = pathlib.Path("/tmp/pd/boiii.exe")
for h in pathlib.Path.home().glob(".local/share/partydeck/handlers/*/handler.json"):
    key = next((k for k in games if k in h.parent.name), None)
    root = next((l / "steamapps/common" / games[key] for l in libs if key and (l / "steamapps/common" / games[key] / "zone").is_dir()), None)
    if not root:
        continue
    d = json.loads(h.read_text())
    d["path_gameroot"] = str(root)
    h.write_text(json.dumps(d, indent=2))
    print(h.parent.name, "->", root)
    if key == "BO3" and boiii.exists():
        shutil.copy2(boiii, root / "boiii.exe")
