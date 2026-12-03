local status_bar_icons = {}

---An icon the mod shows on the status bar for an effect that applies no status effect.
---@class StatusBarIcon
---@field icon_tag string The tag of the `CDT_SkillIcon` row whose icon shows.
---@field effect_id integer The `ID` of the `DT_SkillEffectData` row that gets the assigned status effect.

---@type StatusBarIcon[]
status_bar_icons.ICONS = {
  -- Focus: the Skill command's icon.
  { icon_tag = "UI.Skill.Command.Icon.Skill", effect_id = 12907 },
  -- Focus Magic: the Passive command's icon.
  { icon_tag = "UI.Skill.Command.Icon.Passive", effect_id = 15060 },
}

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
