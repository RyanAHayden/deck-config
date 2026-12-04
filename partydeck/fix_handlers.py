#!/usr/bin/env python3
"""fix_handlers.py LIBRARY — point the Plutonium PartyDeck handlers at LIBRARY/steamapps/common/<game>."""
import json, pathlib, sys
lib = sys.argv[1]
games = {"BO2": "Call of Duty Black Ops II", "BO1": "Call of Duty Black Ops", "WaW": "Call of Duty World at War"}
for h in pathlib.Path.home().glob(".local/share/partydeck/handlers/CoD */handler.json"):
    d = json.loads(h.read_text())
    key = next((k for k in games if k in h.parent.name), None)
    if key:
        d["path_gameroot"] = f"{lib}/steamapps/common/{games[key]}"
        h.write_text(json.dumps(d, indent=2))
        print(h.parent.name, "->", d["path_gameroot"])
