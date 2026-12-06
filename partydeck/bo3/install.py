#!/usr/bin/env python3
"""Install the BO3 (EZZ boiii) PartyDeck setup on this machine; deck-config partydeck.sh then copies it to the deck.

- handler.json -> handlers/CoD BO3 Zombies (keeps this machine's path_gameroot)
- the launch intro hidden in the handler overlay (fuse-overlayfs whiteout): the title screen waits for the video
  to end, ~15 s after the menus are loaded; Steam's own install keeps it
- every profile's EZZ data (windata/AppData/Local/boiii/data/ui_scripts):
  ui_scripts/partydeck (in-game: host port for JOIN LOCAL PARTY, pause-menu SETTINGS, pause list fit, the
  game-over menu), frontend_menus: JOIN LOCAL PARTY in the Zombies menu, party: SETTINGS second in the pause list,
  custom_scripts/zm/partydeck_endgame.gsc: the game-over screen stays until the host picks RESTART or CHANGE MAP.
Safe to run again."""
import json, re, shutil
from pathlib import Path

HERE = Path(__file__).resolve().parent
PD = Path.home() / ".local/share/partydeck"

JOIN = r'''-- PartyDeck: "JOIN LOCAL PARTY" in the Zombies menu (from Blahkaey's original BO3 handler). Joins whichever local
-- instance is hosting a game: the host publishes its port in /dev/shm (ui_scripts/partydeck), which bwrap shares
-- between instances. Fallback: 27017, or 27018 when that is our own port.
local hostPortFile = "Z:\\dev\\shm\\partydeck-bo3-host"
CoD.LobbyButtons.ZM_CONNECT_LAN = {
  stringRef = "JOIN LOCAL PARTY",
  action = function(self, element, controller, param, menu)
    local own = Engine.DvarInt(nil, "net_port")
    local port
    local ok, f = pcall(io.open, hostPortFile, "r")
    if ok and f then
      port = tonumber(f:read("*l"))
      f:close()
    end
    if not port or port == own then
      port = own == 27017 and 27018 or 27017
    end
    Engine.Exec(nil, "connect 127.0.0.1:" .. port)
  end,
  customId = "btnZMConnectLAN"
}
-- Back in the menus: stop advertising a game we no longer host
pcall(function()
  local own = string.format("%d", Engine.DvarInt(nil, "net_port"))
  local f = io.open(hostPortFile, "r")
  local cur = f and f:read("*l")
  if f then f:close() end
  if cur and cur:gsub("%s", "") == own then os.remove(hostPortFile) end
end)

local addCustomButtons = function(controller, menuId, buttonTable, isLeader)'''
ADD_BTN = "    utils.AddLargeButton(controller, buttonTable, CoD.LobbyButtons.ZM_CONNECT_LAN, 1)\n"  # top: the menu opens on it
OLD_BTN = "    utils.AddSmallButton(controller, buttonTable, CoD.LobbyButtons.ZM_CONNECT_LAN, 4)\n"
THEATER = "    utils.AddLargeButton(controller, buttonTable, CoD.LobbyButtons.THEATER_ZM)\n"

SETTINGS = '''  -- PartyDeck: SETTINGS second, right under RESUME GAME (ui_scripts/partydeck)
  if LUI.createMenu.PartyDeckSettingsMenu then
    table.insert(options, math.min(2, #options + 1), { models = { displayText = "SETTINGS", action = openPopup("PartyDeckSettingsMenu") } })
  end
'''
QUIT = '  table.insert(options, { models = { displayText = "QUIT TO DESKTOP", action = OpenPCQuit } })\n'


def patch_frontend(f):
    s = f.read_text()
    head = "local addCustomButtons = function(controller, menuId, buttonTable, isLeader)"
    s = re.sub(r'-- PartyDeck: "JOIN LOCAL PARTY".*?\n' + re.escape(head), lambda m: head, s, flags=re.S)
    assert s.count(head) == 1, f
    s = s.replace(head, JOIN)
    s = s.replace(OLD_BTN, "")
    if ADD_BTN not in s:
        assert s.count(THEATER) == 1, f
        s = s.replace(THEATER, THEATER + ADD_BTN)
    f.write_text(s)


def patch_party(f):
    s = f.read_text()
    if "PartyDeckSettingsMenu" not in s:
        assert s.count(QUIT) == 1, f
        s = s.replace(QUIT, QUIT + SETTINGS)
    f.write_text(s)


h = PD / "handlers/CoD BO3 Zombies"
new = json.loads((HERE / "handler.json").read_text())
old = json.loads((h / "handler.json").read_text())
new["path_gameroot"] = old["path_gameroot"]
(h / "handler.json").write_text(json.dumps(new, indent=2) + "\n")
(h / "overlay/video").mkdir(parents=True, exist_ok=True)
(h / "overlay/video/.wh.bo3_global_logo_logosequence.mkv").touch()

for ui in sorted(PD.glob("profiles/*/windata/AppData/Local/boiii/data/ui_scripts")):
    patch_frontend(ui / "frontend_menus/__init__.lua")
    patch_party(ui / "party/datasources_start_menu_game_options.lua")
    shutil.copytree(HERE / "ui_scripts/partydeck", ui / "partydeck", dirs_exist_ok=True)
    shutil.copytree(HERE / "custom_scripts", ui.parent / "custom_scripts", dirs_exist_ok=True)
    print("BO3 PartyDeck mods:", ui.parents[5].name)
