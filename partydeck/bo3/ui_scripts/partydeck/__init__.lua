-- PartyDeck (deck-config partydeck/bo3, installed by install.py): in-game additions to EZZ boiii.
-- * Publishes the host's port in /dev/shm (shared by PartyDeck's bwrap instances) for JOIN LOCAL PARTY.
-- * Some workshop maps (Lost Souls) replace the pause menu with a single list that has no Settings and shows
--   only 5 rows: adds a SETTINGS popup (BO3's own options widget) for the pause list's SETTINGS entry, and grows
--   the map's list to fit every entry.
-- Everything is pcall'd: on any error the map's menu is left as it was.
if not Engine.IsInGame() then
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

pcall(function()
  local createStartMenu = LUI.createMenu.StartMenu_Main
  LUI.createMenu.StartMenu_Main = function(controller, ...)
    local menu = createStartMenu(controller, ...)
    local ok, err = pcall(fitLists, menu, 0)
    if not ok then
      log("fit error", tostring(err))
    end
    return menu
  end
end)
log("loaded", tostring(Engine.GetCurrentMap()))
