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

-- The assignments for the game session; nil until the first apply that finds every object loaded. Kept so that later
-- applies reuse them: by then the mod's own status effects read as in use. The first apply after a hot reload takes
-- them back from the data asset.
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

---Finds the status effect's entry in the data asset's `OverrideConditionPropertyMap`.
---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect integer `eUnitStatusCondition`.
---@return FUIStatusConditionOverrideProperty?
function status_bar_tables.find_display_entry(data_asset, status_effect)
  local entry = nil
  data_asset.OverrideConditionPropertyMap:ForEach(function(key, value)
    if property_number.read_integer(key:get(), OVERRIDE_MAP_KEY_DESCRIPTION) == status_effect then
      entry = value:get() --[[@as FUIStatusConditionOverrideProperty]]
      return true
    end
  end)
  return entry
end

---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@param icon_tag string
---@return FGameplayTagBrush? # The first row with the icon tag.
function status_bar_tables.find_status_effect_icon_row(status_effect_icon_table, icon_tag)
  local found_row = nil
  status_effect_icon_table:ForEachRow(function(_, row)
    if row.Tag.TagName:ToString() == icon_tag then
      found_row = row
      return true
    end
  end)
  return found_row
end

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect integer `eUnitStatusCondition`.
---@return boolean # Whether the map has an entry for the status effect.
local function switch_on_display(data_asset, status_effect)
  local entry = status_bar_tables.find_display_entry(data_asset, status_effect)
  if not entry then
    return false
  end
  -- The game honours bIsDisplay only while bOverrideDisplay is set.
  entry.bOverrideDisplay = true
  entry.bIsDisplay = true
  return true
end

---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@param icon_tag string
---@return boolean # Whether the table has a row with the icon tag.
local function resize_icon(status_effect_icon_table, icon_tag)
  local row = status_bar_tables.find_status_effect_icon_row(status_effect_icon_table, icon_tag)
  if not row then
    return false
  end
  -- Written through the full path from the row, the form confirmed to change the row in place.
  row.Brush.ImageSize.X = STATUS_BAR_ICON_SIZE
  row.Brush.ImageSize.Y = STATUS_BAR_ICON_SIZE
  return true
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

---@param status_effect_enum UEnum
---@return table<integer, true> # The enum's values.
local function read_defined_status_effects(status_effect_enum)
  ---@type table<integer, true>
  local defined_status_effects = {}
  ---@param _ FName
  ---@param value integer
  status_effect_enum:ForEachName(function(_, value)
    defined_status_effects[value] = true
  end)
  return defined_status_effects
end

---Collects the status effects the game and other mods use: the enum's values, the data asset's entries and the
---status effects of the effect and skill rows.
---@param objects StatusBarObjects
---@return table<integer, true>
local function collect_used_status_effects(objects)
  local used_status_effects = read_defined_status_effects(objects.status_effect_enum)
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

---Reads the status effects an earlier Lua state of the mod assigned, before a hot reload
---(status_bar_icons.find_earlier_status_effects).
---@param objects StatusBarObjects
---@return table<string, integer?> # By icon tag.
local function read_earlier_status_effects(objects)
  ---@type StatusEffectDisplayEntry[]
  local entries = {}
  objects.data_asset.OverrideConditionPropertyMap:ForEach(function(key, value)
    local entry = value:get() --[[@as FUIStatusConditionOverrideProperty]]
    entries[#entries + 1] = {
      status_effect = property_number.read_integer(key:get(), OVERRIDE_MAP_KEY_DESCRIPTION),
      icon_tag = entry.IconTag.TagName:ToString(),
    }
  end)
  return status_bar_icons.find_earlier_status_effects(entries, read_defined_status_effects(objects.status_effect_enum))
end

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect integer `eUnitStatusCondition`.
---@param icon_tag string
local function add_display_entry(data_asset, status_effect, icon_tag)
  if game_objects.read_status_effect_icon_tag(data_asset, status_effect) == icon_tag then
    return
  end
  data_asset.OverrideConditionPropertyMap:Add(status_effect, {
    IconTag = { TagName = FName(icon_tag) },
    bOverrideDisplay = true,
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

---Reads the effect rows that get an icon (status_bar_icons.find_icon); only an element enhancement's parameters are
---read.
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@return StatusBarEffectRow[]
function status_bar_tables.read_icon_effect_rows(skill_effect_table)
  ---@type StatusBarEffectRow[]
  local effect_rows = {}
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
    if icon then
      effect_rows[#effect_rows + 1] = {
        row_name = row_name,
        effect_id = effect_id,
        status_effect = property_number.read_integer(row.statusCondition, row_name .. ".statusCondition"),
        icon = icon,
      }
    end
  end)
  return effect_rows
end

---@param objects StatusBarObjects
---@param matches StatusBarEffectRowMatches
---@return integer # How many of the matched icons now show.
local function write_matches(objects, matches)
  for _, row_write in ipairs(matches.row_writes) do
    local row = objects.skill_effect_table:FindRow(row_write.row_name)
    if not row then
      error(("the effect row %s is missing from the skill effect table"):format(row_write.row_name))
    end
    row.statusCondition = row_write.status_effect
  end
  local shown_count = 0
  for _, icon in ipairs(matches.matched_icons) do
    if resize_icon(objects.status_effect_icon_table, icon.icon_tag) then
      shown_count = shown_count + 1
    end
  end
  return shown_count
end

---@param objects StatusBarObjects
---@param icon_assignments StatusBarIconAssignment[]
---@return integer # How many of the icons now show.
local function show_added_status_effect_icons(objects, icon_assignments)
  -- Only the icons whose row is in the status effect icon table are matched.
  ---@type StatusBarIconAssignment[]
  local copied_assignments = {}
  for _, assignment in ipairs(icon_assignments) do
    add_display_entry(objects.data_asset, assignment.status_effect, assignment.icon.icon_tag)
    if copy_skill_icon_row(objects, assignment.icon.icon_tag) then
      copied_assignments[#copied_assignments + 1] = assignment
    end
  end
  local effect_rows = status_bar_tables.read_icon_effect_rows(objects.skill_effect_table)
  return write_matches(objects, status_bar_icons.match_effect_rows(effect_rows, copied_assignments))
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
    assignments = assignments
      or status_bar_icons.assign_icons(collect_used_status_effects(objects), read_earlier_status_effects(objects))
    shown_count = shown_count + show_added_status_effect_icons(objects, assignments)
  else
    mod_log.write("added no status effect icons")
  end
  mod_log.write(("showing %d status effect icons on the status bar"):format(shown_count))
end

return status_bar_tables
