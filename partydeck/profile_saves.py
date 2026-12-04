#!/usr/bin/env python3
"""Give every PartyDeck profile a save for each Plutonium handler, carrying its own BO2 MP settings.

PartyDeck copies a handler's profile_copy_gamesave into profiles/<name>/gamesaves/<handler> the first time a
profile plays it, which drops the profile's settings. This seeds those saves up front: start from the handler's
default save, then copy the profile's personal dvars (FOV, sensitivity, aim/gamepad, crosshair, frame cap) from
its BO2 MP config into each config file that already has that dvar (gamepad on, BO2 windowed fullscreen). Existing saves are only updated, never
replaced. Usage: profile_saves.py [partydeck_dir]   (default ~/.local/share/partydeck)
"""
import re, shutil, sys
from pathlib import Path

PD = Path(sys.argv[1] if len(sys.argv) > 1 else Path.home() / ".local/share/partydeck")
SRC = "CoD BO2 MP Plutonium"  # where the profiles' settings live
TARGETS = ["CoD BO2 MP Plutonium", "CoD BO2 Zombies Plutonium", "CoD BO1 (Plutonium LAN)", "CoD WaW (Plutonium LAN)"]
PERSONAL = re.compile(r"^(cg_fov\w*|m_pitch|m_yaw|sensitivity|gpad_\w+|input_\w+|aim_\w+|cg_crosshair\w*|com_maxfps)$")
SETA = re.compile(r'^seta (\S+) "(.*)"$')


def dvars(cfg: Path) -> dict:
    return {m[1]: m[2] for line in cfg.read_text(errors="replace").splitlines() if (m := SETA.match(line))}


def apply(cfg: Path, mine: dict) -> int:
    lines, n = cfg.read_text(errors="replace").splitlines(), 0
    for i, line in enumerate(lines):
        m = SETA.match(line)
        if not m:
            continue
        if m[1] == "gpad_enabled":
            v = "1"
        elif m[1] == "r_fullscreen" and cfg.name.startswith("plutonium_"):
            v = "2"  # BO2: windowed fullscreen; exclusive (1) can't set odd splitscreen sizes -> DirectX error
        else:
            v = mine.get(m[1])
        if v is not None and v != m[2]:
            lines[i], n = f'seta {m[1]} "{v}"', n + 1
    cfg.write_text("\n".join(lines) + "\n")
    return n


for prof in sorted(p for p in (PD / "profiles").iterdir() if p.is_dir() and not p.name.startswith(".")):
    src = prof / "gamesaves" / SRC
    mine = {}
    for cfg in sorted(src.rglob("plutonium_mp.cfg")):
        mine = {k: v for k, v in dvars(cfg).items() if PERSONAL.match(k)}
    for h in TARGETS:
        default, save = PD / "handlers" / h / "profile_copy_gamesave", prof / "gamesaves" / h
        if not (PD / "handlers" / h).is_dir():
            continue
        if not save.exists():
            if default.is_dir():
                shutil.copytree(default, save)
            else:
                save.mkdir(parents=True)
            print(f"{prof.name}: created {h}")
        for cfg in sorted(save.rglob("*.cfg")):
            if (n := apply(cfg, mine)):
                print(f"{prof.name}: {h}/{cfg.relative_to(save)}: {n} settings")
