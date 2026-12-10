-- A development probe of the skill tooltip: logs each skill tooltip with its skill, its description from the skill
-- table, the view model and the rich text block, the block's decorators, the tooltip's widget tree and the widgets
-- above it; the tooltip frames' view models; and in battle, target selection with its targets. It also hooks the
-- tooltip's fill and logs each call.

local dev_log = require("dev_log")
local dev_unreal = require("dev_unreal")
local game_objects = require("game.game_objects")
local property_number = require("property_number")

local tooltip_probe = {}

local TOOLTIP_CLASS_NAME = "WBP_Tooltip_Skill_C"
local TOOLTIP_VIEW_MODEL_CLASS_NAME = "VM_Tooltip_C"
local UNIT_SELECT_VIEW_MODEL_CLASS_NAME = "VM_BtlCmdUnitSelect_C"
local PANEL_WIDGET_CLASS_PATH = "/Script/UMG.PanelWidget"
local USER_WIDGET_CLASS_PATH = "/Script/UMG.UserWidget"
local WIDGET_TREE_CLASS_PATH = "/Script/UMG.WidgetTree"
-- eActionCategory's skill.
local SKILL_CATEGORY = 1
-- Deep enough for the tooltip's tree and the screen above it; a cycle would stop here too.
local MAX_WIDGET_DEPTH = 30

-- The paths of the registered hooks; RegisterHook would add a second hook on a second call.
---@type table<string, true>
local registered_hook_paths = {}

---@param widget UWidget A valid widget.
---@return string
local function describe_widget(widget)
  local slot = widget.Slot
  return ("%s (%s), visibility %d, %s"):format(
    widget:GetFName():ToString(),
    dev_unreal.read_class_name(widget),
    property_number.read_integer(widget:GetVisibility(), "UWidget.GetVisibility"),
    slot:IsValid() and "in a " .. dev_unreal.read_class_name(slot) or "in no slot"
  )
end

---@param key FActionKey
---@return string
local function describe_action_key(key)
  return ("category %d, id %d"):format(
    property_number.read_integer(key.Category, "FActionKey.Category"),
    property_number.read_integer(key.ID, "FActionKey.ID")
  )
end

---@param skill_id integer
---@return string
local function read_skill_table_description(skill_id)
  local skill_table = game_objects.find_skill_table()
  if not skill_table then
    return "the skill table isn't loaded"
  end
  local description = "no row with the id"
  skill_table:ForEachRow(function(row_name, row)
    if property_number.read_integer(row.ID, row_name .. ".ID") == skill_id then
      description = dev_log.flatten(row.Description:ToString())
      return true
    end
  end)
  return description
end

---@param text_block UCommonRichTextBlock
local function log_rich_text_block(text_block)
  local decorator_classes = {}
  for _, decorator_class in ipairs(dev_unreal.list_elements(text_block.DecoratorClasses)) do
    decorator_classes[#decorator_classes + 1] = decorator_class:IsValid() and decorator_class:GetFullName() or "none"
  end
  local style_set = text_block.TextStyleSet
  local style_override = text_block.DefaultTextStyleOverrideClass
  dev_log.write(
    ("  description block %s: text: %s; decorator classes: %s; text style set %s; style override %s"):format(
      dev_unreal.read_class_name(text_block),
      dev_log.flatten(text_block.Text:ToString()),
      #decorator_classes > 0 and table.concat(decorator_classes, ", ") or "none",
      style_set:IsValid() and style_set:GetFullName() or "none",
      style_override:IsValid() and style_override:GetFullName() or "none"
    )
  )
end

---Logs the widget and the widgets below it, each further indented.
---@param widget UWidget
---@param indent string
---@param depth integer
local function log_widget_tree(widget, indent, depth)
  if not widget:IsValid() then
    dev_log.write(indent .. "an invalid widget")
    return
  end
  dev_log.write(indent .. describe_widget(widget))
  if depth >= MAX_WIDGET_DEPTH then
    dev_log.write(indent .. "  deeper widgets left out")
    return
  end
  if widget:IsA(PANEL_WIDGET_CLASS_PATH) then
    for _, slot in
      ipairs(dev_unreal.list_elements((widget --[[@as UPanelWidget]]).Slots))
    do
      log_widget_tree(slot.Content, indent .. "  ", depth + 1)
    end
  elseif widget:IsA(USER_WIDGET_CLASS_PATH) then
    local widget_tree = (widget --[[@as UUserWidget]]).WidgetTree
    if widget_tree:IsValid() then
      log_widget_tree(widget_tree.RootWidget, indent .. "  ", depth + 1)
    end
  end
end

---@param widget UWidget A valid widget.
---@return UWidget? # The panel that holds it, else the user widget whose tree it is the root of.
local function find_parent(widget)
  local slot = widget.Slot
  if slot:IsValid() then
    return slot.Parent
  end
  local widget_tree = widget:GetOuter()
  if widget_tree:IsValid() and widget_tree:IsA(WIDGET_TREE_CLASS_PATH) then
    -- A widget tree's outer is its user widget.
    return widget_tree:GetOuter() --[[@as UWidget]]
  end
  return nil
end

---@param tooltip UWBP_Tooltip_Skill_C
local function log_ancestors(tooltip)
  local widget = find_parent(tooltip)
  local depth = 1
  while widget and widget:IsValid() and depth <= MAX_WIDGET_DEPTH do
    dev_log.write(("  above, %d: %s"):format(depth, describe_widget(widget)))
    widget = find_parent(widget)
    depth = depth + 1
  end
end

---@param tooltip UWBP_Tooltip_Skill_C
---@return string
local function describe_tooltip_text(tooltip)
  local text_block = tooltip.Text_Description
  return text_block:IsValid() and dev_log.flatten(text_block.Text:ToString()) or "no description block"
end

---@param tooltip UWBP_Tooltip_Skill_C
local function log_tooltip(tooltip)
  dev_log.write(
    ("skill tooltip %s, visibility %d"):format(
      tooltip:GetFullName(),
      property_number.read_integer(tooltip:GetVisibility(), "UWidget.GetVisibility")
    )
  )
  local view_model = tooltip.CPP_VM_Tooltip_Skill
  if view_model:IsValid() then
    local key = view_model.ActionKey
    local category = property_number.read_integer(key.Category, "FActionKey.Category")
    local id = property_number.read_integer(key.ID, "FActionKey.ID")
    dev_log.write(
      ("  key category %d, id %d, name %s, view model description: %s; skill table description: %s"):format(
        category,
        id,
        view_model.ActionData.Name:ToString(),
        dev_log.flatten(view_model.ActionData.Description:ToString()),
        category == SKILL_CATEGORY and read_skill_table_description(id) or "not a skill"
      )
    )
  else
    dev_log.write("  no view model")
  end
  local text_block = tooltip.Text_Description
  if text_block:IsValid() then
    log_rich_text_block(text_block)
  else
    dev_log.write("  no description block")
  end
  log_widget_tree(tooltip, "  tree: ", 0)
  log_ancestors(tooltip)
end

---@param path string
---@param callback fun(context: UObject, ...)
local function register_hook(path, callback)
  if registered_hook_paths[path] ~= nil then
    return
  end
  local hooked_function = StaticFindObject(path)
  if not (hooked_function and hooked_function:IsValid()) then
    dev_log.write(path .. " isn't loaded; not hooked")
    return
  end
  RegisterHook(path, callback)
  registered_hook_paths[path] = true
  dev_log.write("hooked " .. path)
end

---Hooks the tooltip's fill and the setting of its view model, by the path of its class.
---@param tooltip UWBP_Tooltip_Skill_C
local function register_tooltip_hooks(tooltip)
  -- The full name is the class's class, a space, then the class's path.
  local full_name = tooltip:GetClass():GetFullName()
  local class_path = full_name:match("^%S+ (.+)$") or error("the tooltip class's full name has no path: " .. full_name)
  dev_log.write("skill tooltip class " .. class_path)
  ---@param context UObject
  ---@param key RemoteUnrealParam<FActionKey>
  register_hook(class_path .. ":SetDescriptData", function(context, key)
    -- UE4SS passes a hook's context wrapped as a RemoteUnrealParam (docs: RegisterHook), unlike its definitions say.
    local hooked_tooltip = (context --[[@as RemoteUnrealParam<UWBP_Tooltip_Skill_C>]]):get()
    dev_log.write(
      ("SetDescriptData: key %s, description block: %s"):format(
        describe_action_key(key:get()),
        describe_tooltip_text(hooked_tooltip)
      )
    )
    ExecuteInGameThread(function()
      if hooked_tooltip:IsValid() then
        dev_log.write("SetDescriptData, a tick later: " .. describe_tooltip_text(hooked_tooltip))
      end
    end)
  end)
  ---@param _ UObject
  ---@param view_model RemoteUnrealParam<UCPP_VM_Tooltip_Skill>
  register_hook(class_path .. ":SetCPP_VM_Tooltip_Skill", function(_, view_model)
    local skill_view_model = view_model:get()
    dev_log.write(
      "SetCPP_VM_Tooltip_Skill: "
        .. (skill_view_model:IsValid() and describe_action_key(skill_view_model.ActionKey) or "no view model")
    )
  end)
end

local function log_tooltip_view_models()
  -- FindAllOf returns instances of the class it names.
  local view_models = FindAllOf(TOOLTIP_VIEW_MODEL_CLASS_NAME) --[[@as UCPP_VM_Tooltip[]?]]
  for _, view_model in ipairs(view_models or {}) do
    dev_log.write(
      ("tooltip frame view model %s: display %s, is displayed %s, suppressed %s, key %s, style %s"):format(
        view_model:GetFullName(),
        tostring(view_model.bDisplay),
        tostring(view_model.IsDisplayTooltip),
        tostring(view_model.bIsSuppressed),
        describe_action_key(view_model.ActionKey),
        view_model.CurrentStyleTag.TagName:ToString()
      )
    )
  end
end

---@return table<integer, string> # A description of each unit in battle by its unique id.
local function describe_units_by_unique_id()
  ---@type table<integer, string>
  local description_by_unique_id = {}
  for _, layout in ipairs(game_objects.find_unit_layouts() or {}) do
    local unit = layout.CPP_VM_BtlUnitParam
    if unit and unit:IsValid() then
      description_by_unique_id[property_number.read_integer(unit.UniqueID, "VM_BtlUnitParam.UniqueID")] = ("%s (relation %d, %s, target select state %d)"):format(
        unit.ShortName:ToString(),
        property_number.read_integer(unit:GetRelation(), "VM_BtlUnitParam.GetRelation"),
        unit.bIsAnalyzed and "analysed" or "not analysed",
        property_number.read_integer(unit.TargetSelectState, "VM_BtlUnitParam.TargetSelectState")
      )
    end
  end
  return description_by_unique_id
end

---@param ids TArray<integer>
---@param description_by_unique_id table<integer, string>
---@return string
local function describe_units(ids, description_by_unique_id)
  local descriptions = {}
  for _, id in ipairs(dev_unreal.list_elements(ids)) do
    local unique_id = property_number.read_integer(id, "a unit's unique id")
    descriptions[#descriptions + 1] = ("%d %s"):format(
      unique_id,
      description_by_unique_id[unique_id] or "(no unit layout)"
    )
  end
  return #descriptions > 0 and table.concat(descriptions, ", ") or "none"
end

---@param view_model UCPP_VM_BtlCmdUnitSelect
---@param description_by_unique_id table<integer, string>
local function log_unit_select(view_model, description_by_unique_id)
  local skill = view_model.CmdSkillData
  local spec = view_model.SkillTargetingSpec
  dev_log.write(
    (
      "target selection %s: skill %d, multi-target %s, can be AoE %s, focus single %s, decide single %s, "
      .. "spread %s, default relation %d, default unit %d, focus base unit %d"
    ):format(
      view_model:GetFullName(),
      property_number.read_integer(skill.ID, "CmdSkillData.ID"),
      tostring(view_model:IsMultiTarget()),
      tostring(view_model.bCanBeAoE),
      tostring(spec.bFocusSingleTarget),
      tostring(spec.bDecideSingleTarget),
      tostring(spec.bEnableSpread),
      property_number.read_integer(view_model.SkillDefaultRelation, "SkillDefaultRelation"),
      property_number.read_integer(view_model.SkillDefaultUniqueId, "SkillDefaultUniqueId"),
      property_number.read_integer(view_model.FocusBaseUniqueId, "FocusBaseUniqueId")
    )
  )
  dev_log.write("  targets: " .. describe_units(view_model.targetUniqueIdList, description_by_unique_id))
end

local function log_unit_selects()
  -- FindAllOf returns instances of the class it names, and nil outside a battle.
  local view_models = FindAllOf(UNIT_SELECT_VIEW_MODEL_CLASS_NAME) --[[@as UCPP_VM_BtlCmdUnitSelect[]?]]
  if not view_models then
    dev_log.write("no target selection view model")
    return
  end
  local description_by_unique_id = describe_units_by_unique_id()
  for _, view_model in ipairs(view_models) do
    log_unit_select(view_model, description_by_unique_id)
  end
end

---Logs the skill tooltips, the tooltip frames and target selection, and hooks the tooltip's functions once one
---exists; it calls the game's functions, so it runs on the game thread.
function tooltip_probe.log_tooltips()
  -- FindAllOf returns instances of the class it names.
  local tooltips = FindAllOf(TOOLTIP_CLASS_NAME) --[[@as UWBP_Tooltip_Skill_C[]?]]
  dev_log.write(("%d skill tooltips"):format(tooltips and #tooltips or 0))
  for _, tooltip in ipairs(tooltips or {}) do
    log_tooltip(tooltip)
  end
  if tooltips and tooltips[1] then
    register_tooltip_hooks(tooltips[1])
  end
  log_tooltip_view_models()
  log_unit_selects()
end

return tooltip_probe
