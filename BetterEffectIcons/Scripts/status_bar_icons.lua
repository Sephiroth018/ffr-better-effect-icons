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

return status_bar_icons
