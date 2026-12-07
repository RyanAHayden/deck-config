-- PartyDeck (deck-config partydeck/bo3, installed by install.py): in-game additions to EZZ boiii.
-- * Publishes the host's port in /dev/shm (shared by PartyDeck's bwrap instances) for JOIN LOCAL PARTY.
-- * Some workshop maps (Lost Souls) replace the pause menu with a single list that has no Settings and shows
--   only 5 rows: adds a SETTINGS popup (BO3's own options widget) for the pause list's SETTINGS entry, and grows
--   the map's list to fit every entry.
-- * Game over (with custom_scripts/zm/partydeck_endgame.gsc): RESTART or MAIN MENU for the host.
-- * The others auto-join a local instance's game from the menus.
-- * Menu music only from player 1; SETTINGS in the pause list even when a map brings its own list (zm_cck).
-- Everything is pcall'd: on any error the map's menu is left as it was.
if not Engine.IsInGame() then
  -- Menu music only from player 1 (instance 0: handler.json gives each instance net_port 27020 + its number; a
  -- dvar of our own set on the command line doesn't survive). The music volume is a profile setting, readable once
  -- a player has signed in: the others' is set to 0 at the lobby, and their own value kept in
  -- partydeck_music.txt (game dir, so per profile) for when that profile is player 1 again.
  pcall(function()
    local player1 = Engine.DvarInt(nil, "net_port") == 27020
    local newMenu = CoD.Menu.NewForUIEditor
    local done = false
    CoD.Menu.NewForUIEditor = function(name, ...)
      local menu = newMenu(name, ...)
      -- a flag, not unhooking: the RESTART relaunch below wraps this and puts it back
      if done then
        return menu
      end
      local ok, err = pcall(function()
        local c = Engine.GetPrimaryController()
        -- the Lobby menu comes after sign-in: before it the profile's own values aren't read yet
        if name ~= "Lobby" then
          return
        end
        -- GetProfileVarFloat gives nil, GetProfileVarInt the float's bits
        local bits = Engine.GetProfileVarInt(c, "snd_menu_music")
        local vol = bits == 0 and 0 or (1 + bits % 2 ^ 23 / 2 ^ 23) * 2 ^ (math.floor(bits / 2 ^ 23) % 256 - 127)
        done = true
        local f = io.open("partydeck_music.txt", "r")
        local saved = f and tonumber(f:read("*l"))
        if f then f:close() end
        if player1 and saved then
          Engine.SetProfileVar(c, "snd_menu_music", saved)
          io.open("partydeck_music.txt", "w"):close() -- emptied: os.remove doesn't exist here
        elseif not player1 and vol > 0 then
          f = io.open("partydeck_music.txt", "w")
          f:write(tostring(vol), "\n")
          f:close()
          Engine.SetProfileVar(c, "snd_menu_music", 0)
        end
        Engine.CommitProfileChanges(c)
        local l = io.open("Z:\\dev\\shm\\partydeck-bo3-settings.log", "a")
        l:write("music ", tostring(Engine.DvarInt(nil, "net_port")), " ", tostring(player1), " ", tostring(vol), " -> ", tostring(Engine.GetProfileVarInt(c, "snd_menu_music")), " at ", tostring(name), "\n")
        l:close()
      end)
      if not ok then
        local l = io.open("Z:\\dev\\shm\\partydeck-bo3-settings.log", "a")
        l:write("music error ", tostring(err), "\n")
        l:close()
      end
      return menu
    end
  end)
  -- the game-over menu's RESTART went back to the lobby (an in-game restart or map change loses these scripts):
  -- start the same game again
  pcall(function()
    pcall(function() local l = io.open("Z:\\dev\\shm\\partydeck-bo3-settings.log", "a") l:write("relaunch dvar " .. tostring(Engine.DvarInt(nil, "partydeck_relaunch")), "\n") l:close() end)
    if Engine.DvarInt(nil, "partydeck_relaunch") == 1 then
      Engine.SetDvar("partydeck_relaunch", 0)
      -- once the lobby menu is made (this file runs too early, and Lua timers stop later in the load)
      local newMenu = CoD.Menu.NewForUIEditor
      CoD.Menu.NewForUIEditor = function(name, ...)
        local menu = newMenu(name, ...)
        if name == "Lobby" then
          CoD.Menu.NewForUIEditor = newMenu
          Engine.SetDvar("party_minplayers", 1)
          pcall(function() local l = io.open("Z:\\dev\\shm\\partydeck-bo3-settings.log", "a") l:write("relaunch: launchgame", "\n") l:close() end)
          Engine.Exec(nil, "launchgame")
        end
        return menu
      end
    end
  end)
  -- Private game countdown: 2 s instead of 9. Logs the defaults, since the unit isn't documented: values near 9000 mean ms.
  pcall(function()
    local l = io.open("Z:\\dev\\shm\\partydeck-bo3-settings.log", "a")
    for _, d in ipairs({ "lobbyTimerZMStartInterval", "lobbyTimerStartInterval" }) do
      local v = Engine.DvarInt(nil, d)
      if l then
        l:write("countdown ", d, " was ", tostring(v), "\n")
      end
      -- keep the unit the default uses
      Engine.SetDvar(d, (v and v >= 1000) and 2000 or 2)
    end
    if l then
      l:close()
    end
  end)
  -- Title screen (menu "Main"): it waits for a button press, and a synthetic gamepad_button event doesn't count. Catch the
  -- callback it registers for A (or Start) and call it 2 s after it opens.
  pcall(function()
    local origAdd = CoD.Menu.AddButtonCallbackFunction
    if type(origAdd) ~= "function" then
      return
    end
    CoD.Menu.AddButtonCallbackFunction = function(self, element, controller, button, ...)
      if self and self.menuName == "Main" and not self.partydeckTitle
        and (button == Enum.LUIButton.LUI_KEY_XBA_PSCROSS or button == Enum.LUIButton.LUI_KEY_START) then
        local cb = select(2, ...)
        if type(cb) == "function" then
          self.partydeckTitle = true
          local menu = self
          pcall(function()
            menu:addElement(LUI.UITimer.newElementTimer(2000, true, function()
              local c = Engine.GetPrimaryController() or controller or 0
              local ok, err = pcall(cb, element, menu, c)
              local l = io.open("Z:\\dev\\shm\\partydeck-bo3-settings.log", "a")
              l:write("title press ", tostring(button), " ", tostring(ok), " ", tostring(err), "\n")
              l:close()
            end))
          end)
        end
      end
      return origAdd(self, element, controller, button, ...)
    end
  end)
  -- Auto-join: from the menus (the Lobby menu lasts the whole frontend), connect to whichever local instance is hosting
  -- a game, as JOIN LOCAL PARTY does: the host writes its port to /dev/shm when its game loads and empties it back in the
  -- menus. Tries every 2 s, then waits 15 s after a connect, so one that fails (host still loading) is retried.
  pcall(function()
    local own = Engine.DvarInt(nil, "net_port")
    local newMenu = CoD.Menu.NewForUIEditor
    CoD.Menu.NewForUIEditor = function(name, ...)
      local menu = newMenu(name, ...)
      if name == "Lobby" and menu and not menu.partydeckAutoJoin then
        menu.partydeckAutoJoin = true
        local quiet = 0
        local beat, seen, changed = 0, {}, {}
        pcall(function()
          menu:addElement(LUI.UITimer.newElementTimer(2000, false, function()
            -- MIN PLAYERS: every instance in the menus bumps its heartbeat file; ones that changed since the last tick are
            -- running, and their count goes to partydeck_minplayers for the host's game (custom_scripts' partydeck_minplayers.gsc)
            pcall(function()
              beat = beat + 1
              local w = io.open("Z:\\dev\\shm\\partydeck-bo3-alive-" .. own, "w")
              if w then
                w:write(tostring(beat))
                w:close()
              end
              local alive = 0
              for p = 27020, 27023 do
                local r = io.open("Z:\\dev\\shm\\partydeck-bo3-alive-" .. p, "r")
                local v = r and r:read("*l")
                if r then
                  r:close()
                end
                if v and v ~= seen[p] then
                  changed[p] = beat
                end
                seen[p] = v
                -- changed within the last 3 ticks: the timers of different instances don't line up
                if changed[p] and beat - changed[p] <= 2 then
                  alive = alive + 1
                end
              end
              if alive > 0 then
                Engine.Exec(nil, "set partydeck_minplayers " .. alive)
              end
            end)
            if quiet > 0 then
              quiet = quiet - 1
              return
            end
            local f = io.open("Z:\\dev\\shm\\partydeck-bo3-host", "r")
            local port = f and tonumber(f:read("*l") or "")
            if f then
              f:close()
            end
            if port and port ~= own and not Engine.IsInGame() then
              quiet = 7
              local l = io.open("Z:\\dev\\shm\\partydeck-bo3-settings.log", "a")
              if l then
                l:write("autojoin ", tostring(own), " -> ", tostring(port), "\n")
                l:close()
              end
              Engine.Exec(nil, "connect 127.0.0.1:" .. port)
            end
          end))
        end)
      end
      return menu
    end
  end)
  return
end


-- Hosting a game: tell the other local instances which port to join (frontend_menus' JOIN LOCAL PARTY reads it)
pcall(function()
  if Engine.DvarBool(nil, "sv_running") then
    local f = io.open("Z:\\dev\\shm\\partydeck-bo3-host", "w")
    f:write(string.format("%d", Engine.DvarInt(nil, "net_port")), "\n")
    f:close()
  end
end)

local function log(...)
  local f = io.open("Z:\\dev\\shm\\partydeck-bo3-settings.log", "a")
  if f then
    f:write(table.concat({ ... }, " "), "\n")
    f:close()
  end
end

pcall(require, "ui.uieditor.widgets.StartMenu.StartMenu_Options")

LUI.createMenu.PartyDeckSettingsMenu = function(controller)
  local self = CoD.Menu.NewForUIEditor("PartyDeckSettingsMenu")
  self:setOwner(controller)
  self:setLeftRight(true, true, 0, 0)
  self:setTopBottom(true, true, 0, 0)
  self:playSound("menu_open", controller)
  self.buttonModel = Engine.CreateModel(Engine.GetModelForController(controller), "PartyDeckSettingsMenu.buttonPrompts")
  self.anyChildUsesUpdateState = true

  local bg = LUI.UIImage.new()
  bg:setLeftRight(true, true, 0, 0)
  bg:setTopBottom(true, true, 0, 0)
  bg:setRGB(0, 0, 0)
  bg:setAlpha(0.85)
  self:addElement(bg)

  local options = CoD.StartMenu_Options.new(self, controller)
  options:setLeftRight(true, false, 64, 64 + 1152)
  options:setTopBottom(true, false, 120, 120 + 520)
  self:addElement(options)
  self.Options = options

  self:AddButtonCallbackFunction(self, controller, Enum.LUIButton.LUI_KEY_XBB_PSCIRCLE, nil, function(element, menu, controller)
    GoBack(self, controller)
    return true
  end, function(element, menu, controller)
    CoD.Menu.SetButtonLabel(menu, Enum.LUIButton.LUI_KEY_XBB_PSCIRCLE, "MENU_BACK")
    return true
  end, false)

  options.id = "Options"
  self:processEvent({ name = "menu_loaded", controller = controller })
  self:processEvent({ name = "update_state", menu = self })
  if not self:restoreState() then
    options:processEvent({ name = "gain_focus", controller = controller })
  end
  LUI.OverrideFunction_CallOriginalSecond(self, "close", function(element)
    element.Options:close()
    Engine.UnsubscribeAndFreeModel(Engine.GetModel(Engine.GetModelForController(controller), "PartyDeckSettingsMenu.buttonPrompts"))
  end)
  return self
end
log("settings menu", tostring(CoD.StartMenu_Options ~= nil))

-- Grow the map's pause list: after the pause menu is built, find lists bound to the options data source
local function fitLists(element, depth)
  if depth > 12 then
    return
  end
  if type(element.setVerticalCount) == "function" then
    local count = BoiiiStartMenuOptionCount or 0
    log("list", tostring(element.id), tostring(element.dataSourceName), tostring(element.vCount), "rows", count)
    if element.dataSourceName == "StartMenuGameOptions" and count > 5 then
      -- Rows keep their height: stretch the list to fit them
      local rows = element.vCount or 5
      local _, top, _, bottom = element:getLocalRect()
      element:setVerticalCount(count)
      element:setTopBottom(true, false, top, top + (bottom - top) * count / rows)
      log("fit", rows, "->", count, top, bottom)
    end
  end
  local child = element:getFirstChild()
  while child do
    fitLists(child, depth + 1)
    child = child:getNextSibling()
  end
end

-- SETTINGS second in the pause list, whichever data source fills it: a map can bring its own (zm_cck does), and
-- that one has no SETTINGS (party/datasources_start_menu_game_options.lua only adds it to EZZ's)
local function addSettings(ds)
  if not ds or ds.partydeckSettings or type(ds.prepare) ~= "function" then
    return
  end
  local prepare = ds.prepare
  ds.prepare = function(controller, list, filter)
    prepare(controller, list, filter)
    local items = list.customDataSourceHelper and list[list.customDataSourceHelper]
    if not items then
      log("settings: no items")
      return
    end
    for _, item in ipairs(items) do
      local m = Engine.GetModel(item.model, "displayText")
      if m and Engine.GetModelValue(m) == "SETTINGS" then
        return
      end
    end
    local root = Engine.CreateModel(Engine.GetModelForController(controller), list.customDataSourceHelper)
    local have = {}
    for _, item in ipairs(items) do
      local m = Engine.GetModel(item.model, "displayText")
      if m then
        have[tostring(Engine.GetModelValue(m))] = true
      end
    end
    local function add(id, text, popup, at)
      if have[text] then
        return
      end
      local model = Engine.CreateModel(root, id)
      Engine.SetModelValue(Engine.CreateModel(model, "displayText"), text)
      Engine.SetModelValue(Engine.CreateModel(model, "action"), function(self, element, c)
        OpenPopup(self, popup, c)
      end)
      table.insert(items, at or (#items + 1), { model = model })
    end
    add("partydeckSettings", "SETTINGS", "PartyDeckSettingsMenu", math.min(2, #items + 1))
    -- the host extras EZZ's own pause list has, minus CHANGE MAP (party/datasources_start_menu_game_options.lua), before END GAME
    if Engine.IsLobbyHost(Enum.LobbyType.LOBBY_TYPE_GAME) then
      local at = math.max(1, #items)
      -- not EZZ's CHANGE MAP: it crashed the host on a usermap (BlackOps3.exe+0x141D00376)
      for _, e in ipairs({ { "partydeckKick", "^3KICK PLAYERS", "BoiiiKickPlayersMenu" },
        { "partydeckTweaks", "^3GAME TWEAKS", "BoiiiGameTweaksMenu" } }) do
        if LUI.createMenu[e[3]] then
          add(e[1], e[2], e[3], at)
          at = at + 1
        end
      end
    end
    BoiiiStartMenuOptionCount = #items
    log("settings added", #items)
  end
  ds.partydeckSettings = true
end

pcall(function()
  local createStartMenu = LUI.createMenu.StartMenu_Main
  LUI.createMenu.StartMenu_Main = function(controller, ...)
    pcall(addSettings, DataSources.StartMenuGameOptions)
    local menu = createStartMenu(controller, ...)
    local ok, err = pcall(fitLists, menu, 0)
    if not ok then
      log("fit error", tostring(err))
    end
    return menu
  end
end)
log("loaded", tostring(Engine.GetCurrentMap()))


-- Game over: custom_scripts/zm/partydeck_endgame.gsc holds the GAME OVER screen and sets partydeck_game_over; the
-- pause menu can't open there, so the host gets this (4 = it's up). Both choices leave through the lobby (2), the way a game
-- normally ends: an in-game map_restart or map change loses these ui_scripts until the next game from the lobby.
local function toLobby(relaunch)
  return function()
    log("end game choice restart=" .. relaunch)
    -- RESTART: map_restart in the map (custom_scripts' partydeck_endgame.gsc); the other choice leaves through the lobby
    Engine.Exec(nil, "set partydeck_game_over " .. (relaunch == 1 and 3 or 2))
  end
end

DataSources.PartyDeckEndGame = ListHelper_SetupDataSource("PartyDeckEndGame", function(controller)
  return {
    { models = { displayText = "RESTART", action = toLobby(1) } },
    { models = { displayText = "MAIN MENU", action = toLobby(0) } },
  }
end)

LUI.createMenu.PartyDeckEndGameMenu = function(controller)
  local self = CoD.Menu.NewForUIEditor("PartyDeckEndGameMenu")
  self:setOwner(controller)
  self:setLeftRight(true, true, 0, 0)
  self:setTopBottom(true, true, 0, 0)
  self.buttonModel = Engine.CreateModel(Engine.GetModelForController(controller), "PartyDeckEndGameMenu.buttonPrompts")
  self.anyChildUsesUpdateState = true

  local list = LUI.UIList.new(self, controller, 2, 0, nil, false, false, 0, 0, false, false)
  list:makeFocusable()
  list:setLeftRight(false, false, -190, 190)
  list:setTopBottom(true, false, 440, 550)
  list:setWidgetType(CoD.List1ButtonLarge_PH)
  list:setVerticalCount(2)
  list:setDataSource("PartyDeckEndGame")
  self:addElement(list)
  self.Options = list

  self:AddButtonCallbackFunction(list, controller, Enum.LUIButton.LUI_KEY_XBA_PSCROSS, "ENTER", function(element, menu, c)
    ProcessListAction(self, element, c)
    return true
  end, function(element, menu)
    CoD.Menu.SetButtonLabel(menu, Enum.LUIButton.LUI_KEY_XBA_PSCROSS, "MENU_SELECT")
    return true
  end, false)

  list.id = "Options"
  self:processEvent({ name = "menu_loaded", controller = controller })
  self:processEvent({ name = "update_state", menu = self })
  list:processEvent({ name = "gain_focus", controller = controller })
  LUI.OverrideFunction_CallOriginalSecond(self, "close", function(element)
    element.Options:close()
    Engine.UnsubscribeAndFreeModel(Engine.GetModel(Engine.GetModelForController(controller), "PartyDeckEndGameMenu.buttonPrompts"))
  end)
  return self
end

-- Opens the menu from the in-game HUD (T7Hud_ZM): a poller on it, added when the HUD builds its scoreboard rows (timers
-- on the root or on the HUD that's up when this file runs stop later in the load).
local function addEndGamePoller(hud)
  local ticks = 0
  local lastLateJoin
  hud:addElement(LUI.UITimer.newElementTimer(500, false, function()
    -- custom_scripts/zm/partydeck_latejoin.gsc reports its steps here (GSC can't write files)
    local lj = Engine.DvarString(nil, "partydeck_latejoin")
    if lj and lj ~= "" and lj ~= lastLateJoin then
      lastLateJoin = lj
      log("latejoin", tostring(Engine.DvarInt(nil, "net_port")), lj)
    end
    if Engine.DvarInt(nil, "partydeck_game_over") ~= 1 then
      ticks = 0
      return
    end
    ticks = ticks + 1
    -- 6 s of GAME OVER first
    if ticks == 12 then
      local ok, err = pcall(OpenPopup, hud, "PartyDeckEndGameMenu", 0)
      if ok then
        Engine.Exec(nil, "set partydeck_game_over 4") -- menu is up: keep holding
      else
        log("end game menu", tostring(err))
      end
    end
  end))
end

pcall(function()
  pcall(require, "ui.uieditor.widgets.Scoreboard.ScoreboardRowWidget")
  local newRow = CoD.ScoreboardRowWidget.new
  CoD.ScoreboardRowWidget.new = function(menu, controller, ...)
    if controller == 0 and menu and not menu.partydeckEndGame then
      menu.partydeckEndGame = true
      pcall(addEndGamePoller, menu)
      log("end game poller on", tostring(menu.menuName))
    end
    return newRow(menu, controller, ...)
  end
end)

-- Custom (workshop) maps bring their own HUD, which may not build CoD.ScoreboardRowWidget rows (zm_cck didn't): also
-- attach the poller to any HUD menu as it's made (T7Hud_*, the name the mod tools give a map's HUD).
pcall(function()
  local newMenu = CoD.Menu.NewForUIEditor
  CoD.Menu.NewForUIEditor = function(name, ...)
    local menu = newMenu(name, ...)
    if type(name) == "string" and name:match("^T7Hud") and menu and not menu.partydeckEndGame then
      menu.partydeckEndGame = true
      -- this is the HUD at map start: a game-over flag left from the last game (dvars outlive the map) opened the menu
      -- on joining
      Engine.Exec(nil, "set partydeck_game_over 0")
      pcall(addEndGamePoller, menu)
      log("end game poller on", name)
    end
    return menu
  end
end)
