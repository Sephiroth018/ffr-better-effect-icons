-- The development tools' panel: Ctrl+F5 shows or hides a list of rows, W and S move the highlight, F runs the
-- highlighted row, Esc closes the panel. While it's open the panel takes the input, so that the keys don't reach the
-- game too; the game hides the mouse cursor, so the panel can't be used with the mouse.

local dev_log = require("dev_log")
local game_objects = require("game.game_objects")

local dev_panel = {}

---@class DevPanelRow
---@field label string
---@field run fun() Runs in the game thread.

---@class OpenDevPanel
---@field widget UUserWidget
---@field row_widgets DevPanelRowWidget[]
---@field status_text_block UTextBlock

---A row with its text block.
---@class DevPanelRowWidget
---@field row DevPanelRow
---@field text_block UTextBlock

local UMG_CLASS_PATH_PREFIX = "/Script/UMG."
local PLAYER_CONTROLLER_CLASS_NAME = "PlayerController"
-- Above the game's own widgets.
local VIEWPORT_Z_ORDER = 1000
-- EMouseLockMode's DoNotLock.
local DO_NOT_LOCK_MOUSE = 0
-- ESlateColorStylingMode's UseColor_Specified.
local USE_SPECIFIED_COLOR = 0
local BACKGROUND_COLOR = { R = 0, G = 0, B = 0, A = 0.85 }
local ROW_COLOR = { R = 1, G = 1, B = 1, A = 1 }
local HIGHLIGHTED_ROW_COLOR = { R = 1, G = 0.8, B = 0.2, A = 1 }
local STATUS_COLOR = { R = 0.7, G = 0.7, B = 0.7, A = 1 }
local PANEL_PADDING = { Left = 16, Top = 12, Right = 16, Bottom = 12 }
local ROW_PADDING = { Left = 0, Top = 4, Right = 0, Bottom = 4 }
local STATUS_PADDING = { Left = 0, Top = 12, Right = 0, Bottom = 0 }
local SCREEN_CENTER = { X = 0.5, Y = 0.5 }
local KEY_HINT = "W/S: choose, F: run, Esc: close"

-- The panel while it's open, nil while it's closed. Built on every open, so that a map load needs no handling.
---@type OpenDevPanel?
local open_panel = nil
-- Kept while the panel is closed, so that it opens on the row last chosen.
local highlighted_row_index = 1
-- The runs since the module loaded, so that each run changes the status line, a second of the same row too.
local run_count = 0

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

---@param text_block UTextBlock
---@param color FLinearColor
local function set_text_color(text_block, color)
  text_block:SetColorAndOpacity({ SpecifiedColor = color, ColorUseRule = USE_SPECIFIED_COLOR })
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
  ---@param text string
  ---@param color FLinearColor
  ---@param padding FMargin
  ---@return UTextBlock
  local function add_text_block(text, color, padding)
    local text_block = construct_umg_object("TextBlock", widget_tree) --[[@as UTextBlock]]
    text_block:SetText(FText(text))
    set_text_color(text_block, color)
    vertical_box:AddChildToVerticalBox(text_block):SetPadding(padding)
    return text_block
  end
  ---@type DevPanelRowWidget[]
  local row_widgets = {}
  for row_index, row in ipairs(rows) do
    local color = row_index == highlighted_row_index and HIGHLIGHTED_ROW_COLOR or ROW_COLOR
    row_widgets[row_index] = { row = row, text_block = add_text_block(row.label, color, ROW_PADDING) }
  end
  local status_text_block = add_text_block(KEY_HINT, STATUS_COLOR, STATUS_PADDING)
  return { widget = widget, row_widgets = row_widgets, status_text_block = status_text_block }
end

---The objects that switch the input mode.
---@return APlayerController?
---@return UWidgetBlueprintLibrary? # Both nil when either isn't found.
local function find_input_mode_objects()
  local player_controller = find_player_controller()
  local widget_blueprint_library = game_objects.find_widget_blueprint_library()
  if not (player_controller and widget_blueprint_library) then
    return nil, nil
  end
  return player_controller, widget_blueprint_library
end

---@param rows DevPanelRow[]
local function open(rows)
  local player_controller, widget_blueprint_library = find_input_mode_objects()
  if not (player_controller and widget_blueprint_library) then
    return
  end
  local panel = build_panel(player_controller, widget_blueprint_library, rows)
  -- The widget to focus must be focusable, which a plain user widget isn't. SetIsFocusable can't be called from
  -- UE4SS in this game.
  panel.widget.bIsFocusable = true
  -- Kept before it's shown, so that the panel can be closed even if a call below fails.
  open_panel = panel
  panel.widget:AddToViewport(VIEWPORT_Z_ORDER)
  widget_blueprint_library:SetInputMode_UIOnlyEx(player_controller, panel.widget, DO_NOT_LOCK_MOUSE, false)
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
  local player_controller, widget_blueprint_library = find_input_mode_objects()
  if not (player_controller and widget_blueprint_library) then
    return
  end
  widget_blueprint_library:SetInputMode_GameOnly(player_controller, false)
end

---@return OpenDevPanel? # nil while the panel is closed.
local function find_open_panel()
  -- A map load removes the panel from the viewport, but the input mode stays the panel's until it's closed.
  if open_panel and not open_panel.widget:IsValid() then
    close()
  end
  return open_panel
end

---@param panel OpenDevPanel
---@return DevPanelRowWidget
local function read_highlighted_row_widget(panel)
  local row_widget = panel.row_widgets[highlighted_row_index]
  if not row_widget then
    error(("the highlighted row %d isn't one of the panel's %d"):format(highlighted_row_index, #panel.row_widgets))
  end
  return row_widget
end

---@param panel OpenDevPanel
---@param step integer 1 moves the highlight down, -1 up; it wraps around.
local function move_highlight(panel, step)
  set_text_color(read_highlighted_row_widget(panel).text_block, ROW_COLOR)
  highlighted_row_index = (highlighted_row_index - 1 + step) % #panel.row_widgets + 1
  set_text_color(read_highlighted_row_widget(panel).text_block, HIGHLIGHTED_ROW_COLOR)
end

---@param panel OpenDevPanel
local function run_highlighted_row(panel)
  local row = read_highlighted_row_widget(panel).row
  run_count = run_count + 1
  -- The markers enclose the run's output in the log, with the status line's run number.
  local marker_prefix = ("===== run %d: %s, "):format(run_count, row.label)
  dev_log.write(marker_prefix .. "start =====")
  -- The panel shows the failure; the log gets the error.
  local has_run, error_message = xpcall(row.run, debug.traceback)
  if has_run then
    dev_log.write(marker_prefix .. "end =====")
  else
    dev_log.write(row.label .. " failed: " .. tostring(error_message))
    dev_log.write(marker_prefix .. "failed =====")
  end
  panel.status_text_block:SetText(
    FText(("Run %d: %s %s"):format(run_count, row.label, has_run and "ran" or "failed, see UE4SS.log"))
  )
end

---Registers the key binds that show the panel with the rows and run them.
---@param rows DevPanelRow[]
function dev_panel.register(rows)
  -- Key binds run outside the game thread, and the panel calls the game's functions. The binds other than Ctrl+F5
  -- return early while the panel is closed: the key is the game's then.
  RegisterKeyBind(Key.F5, { ModifierKey.CONTROL }, function()
    ExecuteInGameThread(function()
      if find_open_panel() then
        close()
      else
        open(rows)
      end
    end)
  end)
  ---@param key integer
  ---@param on_key fun(panel: OpenDevPanel)
  local function bind_panel_key(key, on_key)
    RegisterKeyBind(key, function()
      -- Only plain Lua outside the game thread.
      if not open_panel then
        return
      end
      ExecuteInGameThread(function()
        local panel = find_open_panel()
        if panel then
          on_key(panel)
        end
      end)
    end)
  end
  bind_panel_key(Key.ESCAPE, function(_)
    close()
  end)
  bind_panel_key(Key.W, function(panel)
    move_highlight(panel, -1)
  end)
  bind_panel_key(Key.S, function(panel)
    move_highlight(panel, 1)
  end)
  bind_panel_key(Key.F, run_highlighted_row)
end

return dev_panel
