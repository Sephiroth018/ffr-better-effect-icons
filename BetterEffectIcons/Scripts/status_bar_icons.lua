local mod_log = require("mod_log")
local skill_status_effects = require("skill_status_effects")

local status_bar_icons = {}

---Which effect rows an icon belongs to: the row with an effect id, or every row that adds an element.
---@alias StatusBarIconKind "effect_id" | "element"

---An icon the mod shows on the status bar for effects that apply no status effect.
---@class StatusBarIcon
---@field kind StatusBarIconKind
---@field icon_tag string The tag of the `CDT_SkillIcon` row whose icon shows.

---An icon for the `DT_SkillEffectData` row with an effect id.
---@class EffectIdStatusBarIcon : StatusBarIcon
---@field kind "effect_id"
---@field effect_id integer The row's `ID`.

---An icon for every `DT_SkillEffectData` row that adds an element to the unit's attacks.
---@class ElementStatusBarIcon : StatusBarIcon
---@field kind "element"
---@field element integer `eElement`.

---@alias AnyStatusBarIcon EffectIdStatusBarIcon | ElementStatusBarIcon

---@type AnyStatusBarIcon[]
status_bar_icons.ICONS = {
  -- Focus: the Skill command's icon.
  { kind = "effect_id", icon_tag = "UI.Skill.Command.Icon.Skill", effect_id = 12907 },
  -- Focus Magic: the Passive command's icon.
  { kind = "effect_id", icon_tag = "UI.Skill.Command.Icon.Passive", effect_id = 15060 },
  -- The attack element icons.
  { kind = "element", icon_tag = "UI.Skill.Action.Icon.Fire", element = 1 },
  { kind = "element", icon_tag = "UI.Skill.Action.Icon.Ice", element = 2 },
  { kind = "element", icon_tag = "UI.Skill.Action.Icon.Wind", element = 3 },
  { kind = "element", icon_tag = "UI.Skill.Action.Icon.Earth", element = 4 },
  { kind = "element", icon_tag = "UI.Skill.Action.Icon.Thunder", element = 5 },
  { kind = "element", icon_tag = "UI.Skill.Action.Icon.Water", element = 6 },
  { kind = "element", icon_tag = "UI.Skill.Action.Icon.Light", element = 7 },
  { kind = "element", icon_tag = "UI.Skill.Action.Icon.Dark", element = 8 },
}

-- eSkillEffectType::AddElement and eSkillEffectType::AddElementWhenNoneElement: their first parameter is the element
-- added, their second the one skill the effect is limited to.
local ADD_ELEMENT_EFFECT_TYPES = { [17] = true, [66] = true }
-- The second parameter of an element enhancement that isn't limited to a skill.
local NO_SKILL = -1

---Finds the icon a `DT_SkillEffectData` row gets.
---@param effect_id integer The row's `ID`.
---@param effect_type integer The row's `EffectType`, `eSkillEffectType`.
---@param read_parameters fun(): integer[] Reads the row's `ParamList`; called only for an element enhancement.
---@return AnyStatusBarIcon? # The icon in `ICONS`, nil for none.
function status_bar_icons.find_icon(effect_id, effect_type, read_parameters)
  local parameters = ADD_ELEMENT_EFFECT_TYPES[effect_type] and read_parameters()
  for _, icon in ipairs(status_bar_icons.ICONS) do
    if icon.kind == "effect_id" then
      if icon.effect_id == effect_id then
        return icon
      end
    elseif parameters and parameters[1] == icon.element and parameters[2] == NO_SKILL then
      return icon
    end
  end
  return nil
end

---Tells whether an effect row that gets an icon can take the icon's status effect: a row keeps a status effect of its
---own, which the game or another mod relies on.
---@param status_effect integer The row's `statusCondition`, `eUnitStatusCondition`.
---@param assigned_status_effect integer The status effect assigned to the row's icon.
---@return boolean
function status_bar_icons.can_set_status_effect(status_effect, assigned_status_effect)
  return status_effect == skill_status_effects.NO_STATUS_EFFECT or status_effect == assigned_status_effect
end

-- The highest status effect assigned: `statusCondition` is one byte, and 255 is left out in case the game treats it as
-- invalid.
local HIGHEST_STATUS_EFFECT = 254
-- The lowest: 0 means none.
local LOWEST_STATUS_EFFECT = 1

---Assigns status effects (`eUnitStatusCondition`) that aren't in use, from the highest down.
---@param used_status_effects table<integer, true>
---@param count integer
---@return integer[] # `count` status effects, highest first.
function status_bar_icons.assign_status_effects(used_status_effects, count)
  local assigned = {}
  for status_effect = HIGHEST_STATUS_EFFECT, LOWEST_STATUS_EFFECT, -1 do
    if #assigned == count then
      break
    end
    if not used_status_effects[status_effect] then
      assigned[#assigned + 1] = status_effect
    end
  end
  if #assigned < count then
    error(("only %d of the %d status effects needed are free"):format(#assigned, count))
  end
  return assigned
end

---An icon the mod adds and the status effect assigned to it.
---@class StatusBarIconAssignment
---@field icon AnyStatusBarIcon
---@field status_effect integer `eUnitStatusCondition`.

---An entry of `DA_UI_StatusCondition`'s `OverrideConditionPropertyMap`.
---@class StatusEffectDisplayEntry
---@field status_effect integer The entry's key, `eUnitStatusCondition`.
---@field icon_tag string The entry's `IconTag`.

---Finds the status effects an earlier Lua state of the mod assigned to the icons of `ICONS`, before a hot reload: those
---of the entries with an icon's tag, except a status effect the game defines, which the mod never assigns.
---@param entries StatusEffectDisplayEntry[]
---@param defined_status_effects table<integer, true> The values of `eUnitStatusCondition`.
---@return table<string, integer?> # By icon tag.
function status_bar_icons.find_earlier_status_effects(entries, defined_status_effects)
  ---@type table<string, true?>
  local is_icon_tag = {}
  for _, icon in ipairs(status_bar_icons.ICONS) do
    is_icon_tag[icon.icon_tag] = true
  end
  ---@type table<string, integer?>
  local status_effect_by_icon_tag = {}
  for _, entry in ipairs(entries) do
    if is_icon_tag[entry.icon_tag] and not defined_status_effects[entry.status_effect] then
      status_effect_by_icon_tag[entry.icon_tag] = entry.status_effect
    end
  end
  return status_effect_by_icon_tag
end

---Pairs each icon of `ICONS` with the status effect it already has, or else with one that isn't in use
---(assign_status_effects).
---@param used_status_effects table<integer, true>
---@param status_effect_by_icon_tag table<string, integer?> The status effects icons already have, by icon tag.
---@return StatusBarIconAssignment[] # In the order of `ICONS`.
function status_bar_icons.assign_icons(used_status_effects, status_effect_by_icon_tag)
  ---@type table<integer, true>
  local unavailable_status_effects = {}
  for status_effect in pairs(used_status_effects) do
    unavailable_status_effects[status_effect] = true
  end
  local new_count = 0
  for _, icon in ipairs(status_bar_icons.ICONS) do
    local status_effect = status_effect_by_icon_tag[icon.icon_tag]
    if status_effect then
      unavailable_status_effects[status_effect] = true
    else
      new_count = new_count + 1
    end
  end
  local new_status_effects = status_bar_icons.assign_status_effects(unavailable_status_effects, new_count)
  local assignments = {}
  local new_index = 0
  for index, icon in ipairs(status_bar_icons.ICONS) do
    local status_effect = status_effect_by_icon_tag[icon.icon_tag]
    if not status_effect then
      new_index = new_index + 1
      status_effect = new_status_effects[new_index]
    end
    assignments[index] = { icon = icon, status_effect = status_effect }
  end
  return assignments
end

---A `DT_SkillEffectData` row that gets an icon (find_icon).
---@class StatusBarEffectRow
---@field row_name string
---@field effect_id integer The row's `ID`.
---@field status_effect integer The row's `statusCondition`, `eUnitStatusCondition`.
---@field icon AnyStatusBarIcon

---A status effect to set on a `DT_SkillEffectData` row.
---@class StatusBarRowWrite
---@field row_name string
---@field status_effect integer `eUnitStatusCondition`.

---The effect rows that take their icon's status effect, and the icons they match.
---@class StatusBarEffectRowMatches
---@field row_writes StatusBarRowWrite[]
---@field matched_icons AnyStatusBarIcon[] The icons that a written row has, in the order of the assignments.

---Matches the effect rows that get an icon with the icons' status effects, and logs a row that keeps a status effect of
---its own (can_set_status_effect) and an icon that matches no row. A row whose icon has no assignment is left alone.
---@param effect_rows StatusBarEffectRow[]
---@param assignments StatusBarIconAssignment[]
---@return StatusBarEffectRowMatches
function status_bar_icons.match_effect_rows(effect_rows, assignments)
  ---@type table<AnyStatusBarIcon, integer?>
  local status_effect_by_icon = {}
  for _, assignment in ipairs(assignments) do
    status_effect_by_icon[assignment.icon] = assignment.status_effect
  end
  ---@type StatusBarEffectRowMatches
  local matches = { row_writes = {}, matched_icons = {} }
  ---@type table<AnyStatusBarIcon, true?>
  local is_matched = {}
  for _, row in ipairs(effect_rows) do
    local status_effect = status_effect_by_icon[row.icon]
    if status_effect then
      if status_bar_icons.can_set_status_effect(row.status_effect, status_effect) then
        matches.row_writes[#matches.row_writes + 1] = { row_name = row.row_name, status_effect = status_effect }
        is_matched[row.icon] = true
      else
        mod_log.write(
          ("skill effect %d keeps its status effect %d instead of the one of the status bar icon %s"):format(
            row.effect_id,
            row.status_effect,
            row.icon.icon_tag
          )
        )
      end
    end
  end
  for _, assignment in ipairs(assignments) do
    if is_matched[assignment.icon] then
      matches.matched_icons[#matches.matched_icons + 1] = assignment.icon
    else
      mod_log.write(("no skill effect gets the status bar icon %s"):format(assignment.icon.icon_tag))
    end
  end
  return matches
end

return status_bar_icons
