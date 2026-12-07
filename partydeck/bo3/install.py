#!/usr/bin/env python3
"""Install the BO3 (EZZ boiii) PartyDeck setup on this machine; deck-config partydeck.sh then copies it to the deck.

- handler.json -> handlers/CoD BO3 Zombies (keeps this machine's path_gameroot)
- the launch intro hidden in the handler overlay (fuse-overlayfs whiteout): the title screen waits for the video
  to end, ~15 s after the menus are loaded; Steam's own install keeps it
- every profile's EZZ data (windata/AppData/Local/boiii/data/ui_scripts):
  ui_scripts/partydeck (in-game: host port for JOIN LOCAL PARTY, pause-menu SETTINGS, pause list fit, the
  game-over menu), frontend_menus: JOIN LOCAL PARTY in the Zombies menu, party: SETTINGS second in the pause list,
  custom_scripts/zm/partydeck_endgame.gsc: the game-over screen stays until the host picks RESTART or CHANGE MAP.
- every profile's graphics (boiii_players/config.ini) set light enough for 2-4 copies at once (the 120 fps cap is also set in user/config.cfg, whose com_maxfps beats MaxFPS; Vsync off: on the 240 Hz screen it held the copies at 40 fps), low
  meshes, medium textures and shadows, FXAA off, no SSAO/volumetrics, and a small video memory share each. Borderless fullscreen, so each
  renders at its own split's size. Re-applied on every run: changes made in game last until then.
- every profile's LAN list (Server Browser > LAN): the instances' ports, 27020 + instance number (handler.json)
Safe to run again."""
import json, re, shutil
from pathlib import Path

HERE = Path(__file__).resolve().parent
PD = Path.home() / ".local/share/partydeck"

JOIN = r'''-- PartyDeck: "JOIN LOCAL PARTY" in the Zombies menu (from Blahkaey's original BO3 handler). Joins whichever local
-- instance is hosting a game: the host publishes its port in /dev/shm (ui_scripts/partydeck), which bwrap shares
-- between instances. Ports are 27020 + instance number (handler.json's net_port: the one EZZ saves in config.cfg is
-- stale). Fallback: player 1's 27020, or 27021 when that is our own.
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
      port = own == 27020 and 27021 or 27020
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
  if cur and cur:gsub("%s", "") == own then io.open(hostPortFile, "w"):close() end -- emptied: no os.remove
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

PERF = {
    "MaxFPS": "120", "SmoothFramerate": "0", "FullScreenMode": "2", "ResolutionPercent": "100", "Vsync": "0",
    "VideoMemory": "0.75", "StreamMinResident": "1", "MeshQuality": "2", "TextureFilter": "0", "TextureQuality": "2",
    "TextureQualityFX": "2", "TextureQualityProbes": "3", "TextureQualityBakedSunShadows": "1",
    "DisableDynamicLightShadows": "1", "SpotShadowTextureSize": "1024", "OmniShadowTextureSize": "256",
    "ShadowFiltering": "0", "ActorShadows": "0", "VolumetricLightingEnabled": "0", "OIT": "0",
    "SSAOTechnique": "Disabled", "AATechnique": "None", "MotionBlur": "Off", "SubsurfaceScattering": "0",
}
for ini in sorted(PD.glob("profiles/*/gamesaves/CoD BO3 Zombies/boiii_players/config.ini")):
    s = ini.read_text()
    for k, v in PERF.items():
        s = re.sub(rf'^{k} = "[^"]*"', f'{k} = "{v}"', s, flags=re.M)
    ini.write_text(s)
    # the frame cap that counts: EZZ's saved com_maxfps beats MaxFPS above and a +set com_maxfps on the command line
    cfg = ini.parent / "user/config.cfg"
    if cfg.exists():
        cfg.write_text(re.sub(r'^set com_maxfps "[^"]*"', 'set com_maxfps "120"', cfg.read_text(), flags=re.M))
    lan = ini.parent / "user/lan_servers.txt"
    lan.parent.mkdir(exist_ok=True)
    lan.write_text("".join(f"127.0.0.1:{27020 + i}\n" for i in range(4)))

for ui in sorted(PD.glob("profiles/*/windata/AppData/Local/boiii/data/ui_scripts")):
    patch_frontend(ui / "frontend_menus/__init__.lua")
    patch_party(ui / "party/datasources_start_menu_game_options.lua")
    shutil.copytree(HERE / "ui_scripts/partydeck", ui / "partydeck", dirs_exist_ok=True)
    shutil.copytree(HERE / "custom_scripts", ui.parent / "custom_scripts", dirs_exist_ok=True)
    print("BO3 PartyDeck mods:", ui.parents[5].name)
