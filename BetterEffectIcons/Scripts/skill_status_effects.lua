local skill_status_effects = {}

---The status effect (`eUnitStatusCondition`) that means none.
skill_status_effects.NO_STATUS_EFFECT = 0

---Lists a skill's status effects in the order the selection rule tries them: its own, then its effects'.
---@param own_status_effect integer The skill's own status effect (`eUnitStatusCondition`).
---@param effect_ids integer[] The skill's effect ids in slot order; an unused slot is -1.
---@param status_effect_by_effect_id table<integer, integer?> An effect id that names no effect is absent.
---@param skipped_status_effects table<integer, true?> Status effects left out of the list.
---@return integer[]
function skill_status_effects.list_status_effects(
  own_status_effect,
  effect_ids,
  status_effect_by_effect_id,
  skipped_status_effects
)
  local status_effects = {}
  ---@param status_effect integer?
  local function add(status_effect)
    if
      status_effect
      and status_effect ~= skill_status_effects.NO_STATUS_EFFECT
      and not skipped_status_effects[status_effect]
    then
      status_effects[#status_effects + 1] = status_effect
    end
  end
  add(own_status_effect)
  for _, effect_id in ipairs(effect_ids) do
    add(status_effect_by_effect_id[effect_id])
  end
  return status_effects
end

return skill_status_effects
