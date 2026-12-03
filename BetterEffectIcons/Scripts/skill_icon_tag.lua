local skill_icon_tag = {}

---The generic buff icon and the generic debuff icon.
---@type table<string, true>
local GENERIC_ICON_TAGS = {
  ["UI.Skill.Action.Icon.Support"] = true,
  ["UI.Skill.Action.Icon.BadStatus"] = true,
}

---The tag name of a status effect without an icon.
local NO_ICON_TAG = "None"

---Maps the skills' status effects to their icon tags, reading each status effect's tag once.
---@param skills { status_effects: integer[] }[]
---@param read_icon_tag fun(status_effect: integer): string Reads the tag's name, `None` for a status effect without one.
---@return table<integer, string> # A status effect without an icon tag is absent.
function skill_icon_tag.map_icon_tag_by_status_effect(skills, read_icon_tag)
  local icon_tag_by_status_effect = {}
  ---@type table<integer, true>
  local is_read = {}
  for _, skill in ipairs(skills) do
    for _, status_effect in ipairs(skill.status_effects) do
      if not is_read[status_effect] then
        is_read[status_effect] = true
        local icon_tag = read_icon_tag(status_effect)
        if icon_tag ~= NO_ICON_TAG then
          icon_tag_by_status_effect[status_effect] = icon_tag
        end
      end
    end
  end
  return icon_tag_by_status_effect
end

---Selects the icon tag of the first of a skill's status effects that has one, for a skill that shows a generic icon.
---@param current_tag string The skill's icon tag.
---@param status_effects integer[] The skill's status effects (`eUnitStatusCondition`), first one wins.
---@param icon_tag_by_status_effect table<integer, string?> A status effect without an icon tag is absent.
---@return string? # `nil` when the skill keeps its icon.
function skill_icon_tag.select_status_effect_icon_tag(current_tag, status_effects, icon_tag_by_status_effect)
  if not GENERIC_ICON_TAGS[current_tag] then
    return nil
  end
  for _, status_effect in ipairs(status_effects) do
    local icon_tag = icon_tag_by_status_effect[status_effect]
    if icon_tag then
      return icon_tag
    end
  end
  return nil
end

return skill_icon_tag
