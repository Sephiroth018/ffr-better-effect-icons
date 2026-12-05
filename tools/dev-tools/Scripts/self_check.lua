-- The self-check: asserts the mod's results in the running game and logs PASS or FAIL per check. It states the
-- expected values again rather than reading the mod's constants, so that a wrong constant fails instead of passing.

local copied_row_name = require("copied_row_name")
local dev_log = require("dev_log")
local game_objects = require("game.game_objects")
local property_number = require("property_number")
local skill_icon_tag = require("skill_icon_tag")
local skill_status_effects = require("skill_status_effects")
local skill_tables = require("game.skill_tables")
local status_bar_icons = require("status_bar_icons")
local undefined_status_effects = require("undefined_status_effects")

local self_check = {}

-- The share of a copied status effect icon cropped off each edge.
local STATUS_EFFECT_ICON_CROP = 0.1
-- The image size of the status bar icons the mod resizes.
local STATUS_BAR_ICON_SIZE = 43
-- eUnitStatusCondition::Deffence and the tag of its icon.
local DEFEND_STATUS_EFFECT = 36
local DEFEND_ICON_TAG = "UI.Unit.Condition.Guard"
-- Brushes hold single-precision floats: 0.1 reads back as 0.10000000149.
local FLOAT_TOLERANCE = 1e-6
local MAX_EXAMPLES = 5
local OVERRIDE_MAP_KEY_DESCRIPTION = "a key of DA_UI_StatusCondition.OverrideConditionPropertyMap"
-- game_objects logs which object isn't loaded.
local NOT_LOADED = "a game object it reads isn't loaded"

---The game objects the checks read; nil for one that isn't loaded.
---@class SelfCheckObjects
---@field skill_table GameDataTable<FSKILL_DATA>?
---@field skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>?
---@field skill_icon_table GameDataTable<FGameplayTagBrush>?
---@field status_effect_icon_table GameDataTable<FGameplayTagBrush>?
---@field data_asset UCPP_DA_UI_StatusCondition?
---@field undefined_status_effects table<integer, true>? Read from `eUnitStatusCondition`; they include the status
---effects the mod assigns.

---@class SelfCheck
---@field name string
---@field run fun(objects: SelfCheckObjects): string[] Returns the failures, empty when the check passes.

---@param actual number
---@param expected number
---@return boolean
local function is_near(actual, expected)
  return math.abs(actual - expected) < FLOAT_TOLERANCE
end

---@param brush FSlateBrush
---@return boolean
local function has_status_bar_icon_size(brush)
  return is_near(brush.ImageSize.X, STATUS_BAR_ICON_SIZE) and is_near(brush.ImageSize.Y, STATUS_BAR_ICON_SIZE)
end

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect integer `eUnitStatusCondition`.
---@return string
local function read_icon_tag(data_asset, status_effect)
  return data_asset:GetStatusConditionProperty(status_effect).IconTag.TagName:ToString()
end

---@param objects SelfCheckObjects
---@return string[]
local function check_skill_icons_have_rows(objects)
  local skill_table, skill_icon_table = objects.skill_table, objects.skill_icon_table
  if not (skill_table and skill_icon_table) then
    return { NOT_LOADED }
  end
  ---@type table<string, true>
  local icon_tags = {}
  skill_icon_table:ForEachRow(function(_, row)
    icon_tags[row.Tag.TagName:ToString()] = true
  end)
  local failures = {}
  skill_table:ForEachRow(function(row_name, row)
    local icon_tag = row.SkillIcon.TagName:ToString()
    if not icon_tags[icon_tag] then
      failures[#failures + 1] = ("%s has %s"):format(row_name, icon_tag)
    end
  end)
  return failures
end

---@param objects SelfCheckObjects
---@return string[]
local function check_skill_icons_applied(objects)
  local skill_table, skill_effect_table = objects.skill_table, objects.skill_effect_table
  local data_asset, undefined = objects.data_asset, objects.undefined_status_effects
  if not (skill_table and skill_effect_table and data_asset and undefined) then
    return { NOT_LOADED }
  end
  -- The mod leaves the status effects it assigns out of a skill's status effects.
  local skills = skill_tables.list(skill_table, skill_effect_table, undefined)
  local icon_tag_by_status_effect = skill_icon_tag.map_icon_tag_by_status_effect(skills, function(status_effect)
    return read_icon_tag(data_asset, status_effect)
  end)
  local failures = {}
  for _, skill in ipairs(skills) do
    local icon_tag = skill_icon_tag.select_status_effect_icon_tag(
      skill_tables.find_row(skill_table, skill).SkillIcon.TagName:ToString(),
      skill.status_effects,
      icon_tag_by_status_effect
    )
    if icon_tag then
      failures[#failures + 1] = ("skill %d would get %s"):format(skill.id, icon_tag)
    end
  end
  return failures
end

---@param objects SelfCheckObjects
---@return string[]
local function check_status_effect_icon_rows_copied(objects)
  local status_effect_icon_table, skill_icon_table = objects.status_effect_icon_table, objects.skill_icon_table
  if not (status_effect_icon_table and skill_icon_table) then
    return { NOT_LOADED }
  end
  local failures = {}
  status_effect_icon_table:ForEachRow(function(row_name, row)
    if copied_row_name.is_copied(row_name) then
      return
    end
    local copy_name = copied_row_name.build(row.Tag.TagName:ToString())
    local copy = skill_icon_table:FindRow(copy_name)
    if not copy then
      failures[#failures + 1] = copy_name .. " is missing"
      return
    end
    local region = copy.Brush.UVRegion
    local is_cropped = region.bIsValid
      and is_near(region.min.X, STATUS_EFFECT_ICON_CROP)
      and is_near(region.min.Y, STATUS_EFFECT_ICON_CROP)
      and is_near(region.max.X, 1 - STATUS_EFFECT_ICON_CROP)
      and is_near(region.max.Y, 1 - STATUS_EFFECT_ICON_CROP)
    if not is_cropped then
      failures[#failures + 1] = copy_name .. " isn't cropped"
    end
  end)
  return failures
end

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect integer `eUnitStatusCondition`.
---@return FUIStatusConditionOverrideProperty?
local function find_display_entry(data_asset, status_effect)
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
---@return FGameplayTagBrush?
local function find_row_by_tag(status_effect_icon_table, icon_tag)
  local found_row = nil
  status_effect_icon_table:ForEachRow(function(_, row)
    if row.Tag.TagName:ToString() == icon_tag then
      found_row = row
      return true
    end
  end)
  return found_row
end

---@param objects SelfCheckObjects
---@return string[]
local function check_defend_shows(objects)
  local data_asset, status_effect_icon_table = objects.data_asset, objects.status_effect_icon_table
  if not (data_asset and status_effect_icon_table) then
    return { NOT_LOADED }
  end
  local failures = {}
  local entry = find_display_entry(data_asset, DEFEND_STATUS_EFFECT)
  if not entry then
    failures[#failures + 1] = ("status effect %d has no display entry"):format(DEFEND_STATUS_EFFECT)
  elseif not entry.bIsDisplay then
    failures[#failures + 1] = ("status effect %d isn't displayed"):format(DEFEND_STATUS_EFFECT)
  end
  local row = find_row_by_tag(status_effect_icon_table, DEFEND_ICON_TAG)
  if not row then
    failures[#failures + 1] = "no row is tagged " .. DEFEND_ICON_TAG
  elseif not has_status_bar_icon_size(row.Brush) then
    failures[#failures + 1] = DEFEND_ICON_TAG .. " isn't resized"
  end
  return failures
end

---Collects the status effects of the effect rows each added icon belongs to. Fails a row without a status effect and
---logs one that keeps a status effect of the game's.
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param undefined table<integer, true?>
---@param failures string[] Gets the failures added.
---@return table<StatusBarIcon, table<integer, true>>
local function collect_status_effects_by_icon(skill_effect_table, undefined, failures)
  ---@type table<StatusBarIcon, table<integer, true>>
  local status_effects_by_icon = {}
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
    if not icon then
      return
    end
    local status_effect = property_number.read_integer(row.statusCondition, row_name .. ".statusCondition")
    status_effects_by_icon[icon] = status_effects_by_icon[icon] or {}
    if status_effect == skill_status_effects.NO_STATUS_EFFECT then
      failures[#failures + 1] = ("skill effect %d has no status effect for %s"):format(effect_id, icon.icon_tag)
    elseif undefined[status_effect] then
      status_effects_by_icon[icon][status_effect] = true
    else
      dev_log.write(("skill effect %d keeps the game's status effect %d"):format(effect_id, status_effect))
    end
  end)
  return status_effects_by_icon
end

---@param objects SelfCheckObjects
---@return string[]
local function check_added_status_bar_icons(objects)
  local skill_effect_table, data_asset = objects.skill_effect_table, objects.data_asset
  local status_effect_icon_table, undefined = objects.status_effect_icon_table, objects.undefined_status_effects
  if not (skill_effect_table and data_asset and status_effect_icon_table and undefined) then
    return { NOT_LOADED }
  end
  local failures = {}
  local status_effects_by_icon = collect_status_effects_by_icon(skill_effect_table, undefined, failures)
  ---@type table<integer, StatusBarIcon?>
  local icon_by_status_effect = {}
  for _, icon in ipairs(status_bar_icons.ICONS) do
    local status_effects = status_effects_by_icon[icon]
    if not status_effects then
      failures[#failures + 1] = "no skill effect gets " .. icon.icon_tag
      goto next_icon
    end
    if next(status_effects) == nil then
      failures[#failures + 1] = icon.icon_tag .. " has no status effect of its own"
    end
    for status_effect in pairs(status_effects) do
      local icon_tag = read_icon_tag(data_asset, status_effect)
      if icon_tag ~= icon.icon_tag then
        failures[#failures + 1] = ("status effect %d shows %s, not %s"):format(status_effect, icon_tag, icon.icon_tag)
      end
      local other_icon = icon_by_status_effect[status_effect]
      if other_icon then
        failures[#failures + 1] = ("%s and %s share status effect %d"):format(
          other_icon.icon_tag,
          icon.icon_tag,
          status_effect
        )
      end
      icon_by_status_effect[status_effect] = icon
    end
    do
      local copy_name = copied_row_name.build(icon.icon_tag)
      local copy = status_effect_icon_table:FindRow(copy_name)
      if not copy then
        failures[#failures + 1] = copy_name .. " is missing"
      elseif not has_status_bar_icon_size(copy.Brush) then
        failures[#failures + 1] = copy_name .. " isn't resized"
      end
    end
    ::next_icon::
  end
  return failures
end

---@type SelfCheck[]
local CHECKS = {
  { name = "skill icons have rows", run = check_skill_icons_have_rows },
  { name = "skill icons are applied", run = check_skill_icons_applied },
  { name = "status effect icon rows are copied", run = check_status_effect_icon_rows_copied },
  { name = "Defend shows", run = check_defend_shows },
  { name = "added status bar icons show", run = check_added_status_bar_icons },
}

---@param check_name string
---@param failures string[]
---@return boolean # Whether the check passed.
local function report(check_name, failures)
  if #failures == 0 then
    dev_log.write("PASS " .. check_name)
    return true
  end
  local examples = table.move(failures, 1, math.min(#failures, MAX_EXAMPLES), 1, {})
  dev_log.write(("FAIL %s: %d — %s"):format(check_name, #failures, table.concat(examples, "; ")))
  return false
end

---Runs every check and logs its result; it calls the game's functions, so it runs on the game thread.
function self_check.run()
  local status_effect_enum = game_objects.find_status_effect_enum()
  ---@type SelfCheckObjects
  local objects = {
    skill_table = game_objects.find_skill_table(),
    skill_effect_table = game_objects.find_skill_effect_table(),
    skill_icon_table = game_objects.find_skill_icon_table(),
    status_effect_icon_table = game_objects.find_status_effect_icon_table(),
    data_asset = game_objects.find_status_effect_data_asset(),
    undefined_status_effects = status_effect_enum and undefined_status_effects.collect(status_effect_enum),
  }
  local passed_count = 0
  for _, check in ipairs(CHECKS) do
    if report(check.name, check.run(objects)) then
      passed_count = passed_count + 1
    end
  end
  dev_log.write(("self-check: %d passed, %d failed"):format(passed_count, #CHECKS - passed_count))
end

return self_check
