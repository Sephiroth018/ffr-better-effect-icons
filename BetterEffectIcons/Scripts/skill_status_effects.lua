local skill_status_effects = {}

---The status effect (`eUnitStatusCondition`) that means none.
skill_status_effects.NO_STATUS_EFFECT = 0

---`eRelation`'s `Friendlies`.
skill_status_effects.RELATION_FRIENDLIES = 1

-- `eSkillTargetType` `Self` and `Group`.
local TARGET_TYPE_SELF = 0
local TARGET_TYPE_GROUP = 2

---An entry of a skill's `effectBundleList`.
---@class SkillEffectBundleEntry
---@field effect_id integer An unused slot is -1.
---@field target_type integer `eSkillTargetType`.
---@field target_relation integer `eRelation`.

---A skill's status effects by who gets them, each list in the order the selection rule tries them.
---@class SkillStatusEffects
---@field on_skill_target integer[] Whoever the skill is aimed at gets them; the skill's own status effect is first.
---@field on_caster_side integer[] The caster or its group gets them, wherever the skill is aimed.

---@param entry SkillEffectBundleEntry
---@return boolean
local function is_on_caster_side(entry)
  return entry.target_type == TARGET_TYPE_SELF
    or (entry.target_type == TARGET_TYPE_GROUP and entry.target_relation == skill_status_effects.RELATION_FRIENDLIES)
end

---Says whether a status effect goes into a skill's lists: it's neither none nor skipped.
---@param status_effect integer `eUnitStatusCondition`.
---@param skipped_status_effects table<integer, true?>
---@return boolean
function skill_status_effects.is_listed(status_effect, skipped_status_effects)
  return status_effect ~= skill_status_effects.NO_STATUS_EFFECT and not skipped_status_effects[status_effect]
end

---Lists a skill's status effects by who gets them: its own, then its effects'.
---@param own_status_effect integer The skill's own status effect (`eUnitStatusCondition`).
---@param entries SkillEffectBundleEntry[] The skill's bundle entries in slot order.
---@param status_effect_by_effect_id table<integer, integer?> An effect id that names no effect is absent.
---@param skipped_status_effects table<integer, true?> Status effects left out of the lists.
---@return SkillStatusEffects
function skill_status_effects.list_status_effects(
  own_status_effect,
  entries,
  status_effect_by_effect_id,
  skipped_status_effects
)
  ---@type SkillStatusEffects
  local status_effects = { on_skill_target = {}, on_caster_side = {} }
  ---@param list integer[]
  ---@param status_effect integer?
  local function add(list, status_effect)
    if status_effect and skill_status_effects.is_listed(status_effect, skipped_status_effects) then
      list[#list + 1] = status_effect
    end
  end
  add(status_effects.on_skill_target, own_status_effect)
  for _, entry in ipairs(entries) do
    local list = is_on_caster_side(entry) and status_effects.on_caster_side or status_effects.on_skill_target
    add(list, status_effect_by_effect_id[entry.effect_id])
  end
  return status_effects
end

return skill_status_effects
