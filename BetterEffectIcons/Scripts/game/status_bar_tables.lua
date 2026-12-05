local copied_row_name = require("copied_row_name")
local game_objects = require("game.game_objects")
local mod_log = require("mod_log")
local property_number = require("property_number")
local status_bar_icons = require("status_bar_icons")

local status_bar_tables = {}

-- eUnitStatusCondition::Deffence, which the skill Defend applies; the game hides its icon.
local DEFEND_STATUS_EFFECT = 36
local DEFEND_ICON_TAG = "UI.Unit.Condition.Guard"
-- Two thirds of the 64 pixels of the icons the mod shows on the status bar: they fill their texture, while the
-- game's status badges fill about half of theirs, so this shows them at about the badges' size.
local STATUS_BAR_ICON_SIZE = 43
-- Names a key of the data asset's map in the integer check's error.
local OVERRIDE_MAP_KEY_DESCRIPTION = "a key of DA_UI_StatusCondition.OverrideConditionPropertyMap"

---An icon the mod adds and the status effect assigned to it.
---@class StatusBarIconAssignment
---@field icon StatusBarIcon
---@field status_effect integer `eUnitStatusCondition`.

-- The assignments for the game session; nil until the first apply that finds every object loaded. Kept so that later
-- applies reuse them: by then the mod's own status effects read as in use.
---@type StatusBarIconAssignment[]?
local assignments = nil

---The objects the status bar step reads and writes.
---@class StatusBarObjects
---@field data_asset UCPP_DA_UI_StatusCondition
---@field status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@field skill_icon_table GameDataTable<FGameplayTagBrush>
---@field skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@field skill_table GameDataTable<FSKILL_DATA>
---@field status_effect_enum UEnum

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect integer `eUnitStatusCondition`.
---@return boolean # Whether the map has an entry for the status effect.
local function switch_on_display(data_asset, status_effect)
  local is_found = false
  data_asset.OverrideConditionPropertyMap:ForEach(function(key, value)
    if property_number.read_integer(key:get(), OVERRIDE_MAP_KEY_DESCRIPTION) == status_effect then
      local entry = value:get() --[[@as FUIStatusConditionOverrideProperty]]
      entry.bIsDisplay = true
      is_found = true
      return true
    end
  end)
  return is_found
end

---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@param icon_tag string
---@return boolean # Whether the table has a row with the icon tag.
local function resize_icon(status_effect_icon_table, icon_tag)
  local is_found = false
  status_effect_icon_table:ForEachRow(function(_, row)
    if row.Tag.TagName:ToString() == icon_tag then
      -- Written through the full path from the row, the form confirmed to change the row in place.
      row.Brush.ImageSize.X = STATUS_BAR_ICON_SIZE
      row.Brush.ImageSize.Y = STATUS_BAR_ICON_SIZE
      is_found = true
      return true
    end
  end)
  return is_found
end

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@param status_effect integer `eUnitStatusCondition`.
---@param icon_tag string
---@return boolean # Whether the status effect's icon now shows.
local function show_status_effect_icon(data_asset, status_effect_icon_table, status_effect, icon_tag)
  if not switch_on_display(data_asset, status_effect) then
    mod_log.write(("status effect %d has no display entry, its icon stays hidden"):format(status_effect))
    return false
  end
  if not resize_icon(status_effect_icon_table, icon_tag) then
    mod_log.write(("no status effect icon is tagged %s, status effect %d shows none"):format(icon_tag, status_effect))
    return false
  end
  return true
end

---Collects the status effects the game and other mods use: the enum's values, the data asset's entries and the
---status effects of the effect and skill rows.
---@param objects StatusBarObjects
---@return table<integer, true>
local function collect_used_status_effects(objects)
  ---@type table<integer, true>
  local used_status_effects = {}
  ---@param _ FName
  ---@param value integer
  objects.status_effect_enum:ForEachName(function(_, value)
    used_status_effects[value] = true
  end)
  objects.data_asset.OverrideConditionPropertyMap:ForEach(function(key)
    used_status_effects[property_number.read_integer(key:get(), OVERRIDE_MAP_KEY_DESCRIPTION)] = true
  end)
  objects.skill_effect_table:ForEachRow(function(row_name, row)
    used_status_effects[property_number.read_integer(row.statusCondition, row_name .. ".statusCondition")] = true
  end)
  objects.skill_table:ForEachRow(function(row_name, row)
    used_status_effects[property_number.read_integer(row.statusCondition, row_name .. ".statusCondition")] = true
  end)
  return used_status_effects
end

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect integer `eUnitStatusCondition`.
---@param icon_tag string
local function add_display_entry(data_asset, status_effect, icon_tag)
  if data_asset:GetStatusConditionProperty(status_effect).IconTag.TagName:ToString() == icon_tag then
    return
  end
  data_asset.OverrideConditionPropertyMap:Add(status_effect, {
    IconTag = { TagName = FName(icon_tag) },
    bOverrideDisplay = false,
    bIsDisplay = true,
    bOverrideMinCountDisplay = false,
    MinCountDisplay = 1,
  })
end

---Copies the icon's row from the skill icon table into the status effect icon table, when it's missing there.
---@param objects StatusBarObjects
---@param icon_tag string
---@return boolean # Whether the status effect icon table has the row.
local function copy_skill_icon_row(objects, icon_tag)
  local row_name = copied_row_name.build(icon_tag)
  if objects.status_effect_icon_table:FindRow(row_name) then
    return true
  end
  local is_added = false
  objects.skill_icon_table:ForEachRow(function(skill_icon_row_name, row)
    -- The mod's own rows are cropped copies of status effect icons.
    if row.Tag.TagName:ToString() == icon_tag and not copied_row_name.is_copied(skill_icon_row_name) then
      objects.status_effect_icon_table:AddRow(row_name, row)
      is_added = true
      return true
    end
  end)
  if not is_added then
    mod_log.write(("no skill icon is tagged %s"):format(icon_tag))
  end
  return is_added
end

---Sets the assigned status effect on every effect row whose icon (status_bar_icons.find_icon) has one, unless the row
---keeps its own (status_bar_icons.can_set_status_effect).
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param status_effect_by_icon table<StatusBarIcon, integer>
---@return table<StatusBarIcon, true> # The icons that matched a row.
local function set_effect_status_effects(skill_effect_table, status_effect_by_icon)
  ---@type table<StatusBarIcon, true>
  local matched_icons = {}
  skill_effect_table:ForEachRow(function(row_name, row)
    local effect_id = property_number.read_integer(row.ID, row_name .. ".ID")
    local effect_type = property_number.read_integer(row.EffectType, row_name .. ".EffectType")
    local icon = status_bar_icons.find_icon(effect_id, effect_type, function()
      ---@type integer[]
      local parameters = {}
      row.ParamList:ForEach(function(index, parameter)
        parameters[#parameters + 1] =
          property_number.read_integer(parameter:get(), ("%s.ParamList[%d]"):format(row_name, index))
      end)
      return parameters
    end)
    local status_effect = icon and status_effect_by_icon[icon]
    if not (icon and status_effect) then
      return
    end
    local current_status_effect = property_number.read_integer(row.statusCondition, row_name .. ".statusCondition")
    if status_bar_icons.can_set_status_effect(current_status_effect, status_effect) then
      row.statusCondition = status_effect
      matched_icons[icon] = true
    else
      mod_log.write(
        ("skill effect %d keeps its status effect %d instead of the one of the status bar icon %s"):format(
          effect_id,
          current_status_effect,
          icon.icon_tag
        )
      )
    end
  end)
  return matched_icons
end

---@param objects StatusBarObjects
---@param icon_assignments StatusBarIconAssignment[]
---@return integer # How many of the icons now show.
local function show_added_status_effect_icons(objects, icon_assignments)
  ---@type table<StatusBarIcon, integer>
  local status_effect_by_icon = {}
  for _, assignment in ipairs(icon_assignments) do
    add_display_entry(objects.data_asset, assignment.status_effect, assignment.icon.icon_tag)
    if copy_skill_icon_row(objects, assignment.icon.icon_tag) then
      status_effect_by_icon[assignment.icon] = assignment.status_effect
    end
  end
  local matched_icons = set_effect_status_effects(objects.skill_effect_table, status_effect_by_icon)
  local shown_count = 0
  for icon in pairs(status_effect_by_icon) do
    if not matched_icons[icon] then
      mod_log.write(("no skill effect gets the status bar icon %s"):format(icon.icon_tag))
    elseif resize_icon(objects.status_effect_icon_table, icon.icon_tag) then
      shown_count = shown_count + 1
    end
  end
  return shown_count
end

---@param objects StatusBarObjects
---@return StatusBarIconAssignment[]
local function assign_icons(objects)
  local status_effects =
    status_bar_icons.assign_status_effects(collect_used_status_effects(objects), #status_bar_icons.ICONS)
  local new_assignments = {}
  for index, status_effect in ipairs(status_effects) do
    new_assignments[index] = { icon = status_bar_icons.ICONS[index], status_effect = status_effect }
  end
  return new_assignments
end

---Finds the objects the added icons need besides the two Defend needs.
---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@return StatusBarObjects?
local function find_objects(data_asset, status_effect_icon_table)
  local skill_icon_table = game_objects.find_skill_icon_table()
  local skill_effect_table = game_objects.find_skill_effect_table()
  local skill_table = game_objects.find_skill_table()
  local status_effect_enum = game_objects.find_status_effect_enum()
  if not (skill_icon_table and skill_effect_table and skill_table and status_effect_enum) then
    return nil
  end
  return {
    data_asset = data_asset,
    status_effect_icon_table = status_effect_icon_table,
    skill_icon_table = skill_icon_table,
    skill_effect_table = skill_effect_table,
    skill_table = skill_table,
    status_effect_enum = status_effect_enum,
  }
end

---Returns the status effects assigned to the icons the mod adds, as a set; empty before the first assignment.
---@return table<integer, true>
function status_bar_tables.get_assigned_status_effects()
  ---@type table<integer, true>
  local assigned = {}
  for _, assignment in ipairs(assignments or {}) do
    assigned[assignment.status_effect] = true
  end
  return assigned
end

---Shows the icons of status effects the game hides and of the effects in status_bar_icons.ICONS on a unit's status
---bar, at about the size of the game's status icons. Changes nothing when the data asset or the table isn't loaded,
---and adds no icon when another object isn't; safe to run any number of times.
function status_bar_tables.show_status_effect_icons()
  local data_asset = game_objects.find_status_effect_data_asset()
  local status_effect_icon_table = game_objects.find_status_effect_icon_table()
  if not (data_asset and status_effect_icon_table) then
    mod_log.write("nothing changed on the status bar")
    return
  end

  local shown_count = 0
  if show_status_effect_icon(data_asset, status_effect_icon_table, DEFEND_STATUS_EFFECT, DEFEND_ICON_TAG) then
    shown_count = shown_count + 1
  end
  local objects = find_objects(data_asset, status_effect_icon_table)
  if objects then
    assignments = assignments or assign_icons(objects)
    shown_count = shown_count + show_added_status_effect_icons(objects, assignments)
  else
    mod_log.write("added no status effect icons")
  end
  mod_log.write(("showing %d status effect icons on the status bar"):format(shown_count))
end

return status_bar_tables
