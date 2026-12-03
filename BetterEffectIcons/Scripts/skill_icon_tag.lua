local skill_icon_tag = {}

---The generic buff icon and the generic debuff icon.
---@type table<string, true>
local GENERIC_ICON_TAGS = {
  ["UI.Skill.Action.Icon.Support"] = true,
  ["UI.Skill.Action.Icon.BadStatus"] = true,
}

---The status effect (`eUnitStatusCondition`) that means none.
local NO_STATUS_EFFECT = 0

---Lists a skill's status effects in the order the selection rule tries them: its own, then its effects'.
---@param own_status_effect integer The skill's own status effect (`eUnitStatusCondition`).
---@param effect_ids integer[] The skill's effect ids in slot order; an unused slot is -1.
---@param status_effect_by_effect_id table<integer, integer?> An effect id that names no effect is absent.
---@param skipped_status_effects table<integer, true?> Status effects left out of the list.
---@return integer[]
function skill_icon_tag.list_status_effects(
  own_status_effect,
  effect_ids,
  status_effect_by_effect_id,
  skipped_status_effects
)
  local status_effects = {}
  if own_status_effect ~= NO_STATUS_EFFECT and not skipped_status_effects[own_status_effect] then
    status_effects[#status_effects + 1] = own_status_effect
  end
  for _, effect_id in ipairs(effect_ids) do
    local status_effect = status_effect_by_effect_id[effect_id]
    if status_effect and status_effect ~= NO_STATUS_EFFECT and not skipped_status_effects[status_effect] then
      status_effects[#status_effects + 1] = status_effect
    end
  end
  return status_effects
end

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
