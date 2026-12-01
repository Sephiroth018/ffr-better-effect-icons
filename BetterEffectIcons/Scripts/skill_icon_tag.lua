local skill_icon_tag = {}

---The icon tags the game gives every buff skill and every debuff skill.
---@type table<string, true>
local GENERIC_ICON_TAGS = {
  ["UI.Skill.Action.Icon.Support"] = true,
  ["UI.Skill.Action.Icon.BadStatus"] = true,
}

---Selects the icon tag of the first of a skill's status effects that has one, for a skill that shows a generic icon.
---@param current_tag string The skill's icon tag.
---@param status_effects integer[] The skill's status effects (`eUnitStatusCondition`), first one wins.
---@param icon_tag_by_status_effect table<integer, string> A status effect without an icon tag is absent.
---@return string? # `nil` when the skill keeps its icon.
function skill_icon_tag.select_status_effect_icon_tag(current_tag, status_effects, icon_tag_by_status_effect)
  if not GENERIC_ICON_TAGS[current_tag] then
    return nil
  end
  for _, status_effect in ipairs(status_effects) do
    -- The checker types a map's lookup as never nil.
    ---@type string?
    local icon_tag = icon_tag_by_status_effect[status_effect]
    if icon_tag then
      return icon_tag
    end
  end
  return nil
end

return skill_icon_tag
