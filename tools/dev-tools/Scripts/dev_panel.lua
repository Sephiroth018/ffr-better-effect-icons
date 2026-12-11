-- The development tools' panel: Ctrl+F5 shows or hides a list of rows, a left click on a row runs it, Esc closes the
-- panel. While it's open the panel takes the input and shows the mouse cursor.

local dev_log = require("dev_log")
local game_objects = require("game.game_objects")

local dev_panel = {}

---@class DevPanelRow
---@field label string
---@field run fun() Runs in the game thread.

---A row's widget with the row it runs.
---@class DevPanelRowWidget
---@field text_block UTextBlock
---@field row DevPanelRow

---@class OpenDevPanel
---@field widget UUserWidget
---@field row_widgets DevPanelRowWidget[]

local UMG_CLASS_PATH_PREFIX = "/Script/UMG."
local PLAYER_CONTROLLER_CLASS_NAME = "PlayerController"
-- Above the game's own widgets.
local VIEWPORT_Z_ORDER = 1000
-- ESlateVisibility's Visible: a text block's default ignores the mouse, so IsHovered would stay false.
local VISIBLE = 0
-- EMouseLockMode's DoNotLock.
local DO_NOT_LOCK_MOUSE = 0
local BACKGROUND_COLOR = { R = 0, G = 0, B = 0, A = 0.85 }
local PANEL_PADDING = { Left = 16, Top = 12, Right = 16, Bottom = 12 }
local ROW_PADDING = { Left = 0, Top = 4, Right = 0, Bottom = 4 }
local SCREEN_CENTER = { X = 0.5, Y = 0.5 }

-- The panel while it's open, nil while it's closed. Built on every open, so that a map load needs no handling.
---@type OpenDevPanel?
local open_panel = nil

---@param class_name string A class of UMG, such as `TextBlock`.
---@return UClass
local function find_umg_class(class_name)
  -- The path names a class.
  local class = StaticFindObject(UMG_CLASS_PATH_PREFIX .. class_name) --[[@as UClass?]]
  if not (class and class:IsValid()) then
    error("the UMG class " .. class_name .. " isn't loaded")
  end
  return class
end

---@param class_name string A class of UMG, such as `TextBlock`.
---@param outer UObject
---@return UObject # An object of the class.
local function construct_umg_object(class_name, outer)
  local object = StaticConstructObject(find_umg_class(class_name), outer)
  if not object:IsValid() then
    error("couldn't construct a " .. class_name)
  end
  return object
end

---@return APlayerController?
local function find_player_controller()
  -- FindFirstOf returns an instance of the class it names.
  local player_controller = FindFirstOf(PLAYER_CONTROLLER_CLASS_NAME) --[[@as APlayerController?]]
  if not (player_controller and player_controller:IsValid()) then
    dev_log.write("the panel needs a player controller, and there is none")
    return nil
  end
  return player_controller
end

---@param player_controller APlayerController
---@param widget_blueprint_library UWidgetBlueprintLibrary
---@param rows DevPanelRow[]
---@return OpenDevPanel
local function build_panel(player_controller, widget_blueprint_library, rows)
  -- Create returns a widget of the class it's given.
  local widget = widget_blueprint_library:Create(player_controller, find_umg_class("UserWidget"), player_controller) --[[@as UUserWidget]]
  if not widget:IsValid() then
    error("couldn't create the panel's widget")
  end
  -- Each object is constructed of the class its cast names.
  local widget_tree = construct_umg_object("WidgetTree", widget) --[[@as UWidgetTree]]
  widget.WidgetTree = widget_tree
  local canvas = construct_umg_object("CanvasPanel", widget_tree) --[[@as UCanvasPanel]]
  widget_tree.RootWidget = canvas
  local border = construct_umg_object("Border", widget_tree) --[[@as UBorder]]
  border:SetBrushColor(BACKGROUND_COLOR)
  border:SetPadding(PANEL_PADDING)
  local border_slot = canvas:AddChildToCanvas(border)
  border_slot:SetAutoSize(true)
  border_slot:SetAnchors({ Minimum = SCREEN_CENTER, Maximum = SCREEN_CENTER })
  border_slot:SetAlignment(SCREEN_CENTER)
  local vertical_box = construct_umg_object("VerticalBox", widget_tree) --[[@as UVerticalBox]]
  border:SetContent(vertical_box)
  ---@type DevPanelRowWidget[]
  local row_widgets = {}
  for _, row in ipairs(rows) do
    local text_block = construct_umg_object("TextBlock", widget_tree) --[[@as UTextBlock]]
    text_block:SetText(FText(row.label))
    text_block:SetVisibility(VISIBLE)
    vertical_box:AddChildToVerticalBox(text_block):SetPadding(ROW_PADDING)
    row_widgets[#row_widgets + 1] = { text_block = text_block, row = row }
  end
  return { widget = widget, row_widgets = row_widgets }
end

---@param rows DevPanelRow[]
local function open(rows)
  local player_controller = find_player_controller()
  local widget_blueprint_library = game_objects.find_widget_blueprint_library()
  if not (player_controller and widget_blueprint_library) then
    return
  end
  local panel = build_panel(player_controller, widget_blueprint_library, rows)
  -- The widget to focus must be focusable, which a plain user widget isn't. SetIsFocusable isn't a function UE4SS can
  -- call in this game.
  panel.widget.bIsFocusable = true
  -- Kept before it's shown, so that the panel can be closed even if a call below fails.
  open_panel = panel
  panel.widget:AddToViewport(VIEWPORT_Z_ORDER)
  widget_blueprint_library:SetInputMode_UIOnlyEx(player_controller, panel.widget, DO_NOT_LOCK_MOUSE, false)
  player_controller.bShowMouseCursor = true
end

local function close()
  local panel = open_panel
  if not panel then
    return
  end
  open_panel = nil
  if panel.widget:IsValid() then
    panel.widget:RemoveFromParent()
  end
  local player_controller = find_player_controller()
  local widget_blueprint_library = game_objects.find_widget_blueprint_library()
  if not (player_controller and widget_blueprint_library) then
    return
  end
  widget_blueprint_library:SetInputMode_GameOnly(player_controller, false)
  player_controller.bShowMouseCursor = false
end

---@return boolean
local function is_open()
  -- A map load removes the panel from the viewport.
  return open_panel ~= nil and open_panel.widget:IsValid()
end

local function run_hovered_row()
  if not is_open() then
    return
  end
  ---@cast open_panel OpenDevPanel
  for _, row_widget in ipairs(open_panel.row_widgets) do
    local is_hovered = row_widget.text_block:IsHovered()
    if type(is_hovered) ~= "boolean" then
      error("UWidget.IsHovered returned a " .. type(is_hovered))
    end
    if is_hovered then
      dev_log.write("runs " .. row_widget.row.label)
      row_widget.row.run()
      return
    end
  end
end

---Registers the key binds that show the panel with the rows and run them.
---@param rows DevPanelRow[]
function dev_panel.register(rows)
  -- Key binds run outside the game thread, and the panel calls the game's functions. The binds of the mouse and Esc
  -- return early while the panel is closed, as a click or Esc that is the game's own isn't the panel's.
  RegisterKeyBind(Key.F5, { ModifierKey.CONTROL }, function()
    ExecuteInGameThread(function()
      if is_open() then
        close()
      else
        -- An earlier panel that a map load removed still holds the input mode.
        close()
        open(rows)
      end
    end)
  end)
  RegisterKeyBind(Key.ESCAPE, function()
    if open_panel then
      ExecuteInGameThread(close)
    end
  end)
  RegisterKeyBind(Key.LEFT_MOUSE_BUTTON, function()
    if open_panel then
      ExecuteInGameThread(run_hovered_row)
    end
  end)
end

return dev_panel
