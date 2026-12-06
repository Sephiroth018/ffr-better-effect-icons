local skill_status_effects = require("skill_status_effects")

local resist_prediction = {}

-- eResistance's values for "Resisted", "Immune" and Reflect.
local HALVED = 2
local INVALID = 3
local REFLECT = 5
resist_prediction.REFLECT = REFLECT
-- eUnitStatusCondition's value for Reflect.
resist_prediction.REFLECT_STATUS_EFFECT = 32
-- eSkillAttributeType's value for magic, the only skills Reflect bounces.
local MAGIC = 4
-- A resistance to a status effect is a percentage.
local IMMUNE_RESISTANCE = 100

---Tells whether Reflect bounces a skill: magic that doesn't penetrate Reflect.
---@param skill_attribute_type integer `eSkillAttributeType`.
---@param is_reflect_penetration boolean
---@return boolean
function resist_prediction.is_reflectable(skill_attribute_type, is_reflect_penetration)
  return skill_attribute_type == MAGIC and not is_reflect_penetration
end

---Selects how an enemy resists a skill: Reflect when it reflects the skill, over the game's own indication since a
---reflected skill never hits it; else, where the game shows nothing, for a skill that applies status effects "Immune"
---when it's immune to all of them, "Resisted" when it resists at least one.
---@param is_reflected boolean
---@param is_game_indication_shown boolean Whether the game already shows an indication on the enemy.
---@param deals_damage boolean
---@param is_analysed boolean Whether the enemy is analysed.
---@param read_resistances fun(): integer[] Reads the enemy's resistances to the skill's status effects; called only when
---they decide.
---@return integer? # `eResistance`; nil when the enemy shows nothing.
function resist_prediction.select_resistance(
  is_reflected,
  is_game_indication_shown,
  deals_damage,
  is_analysed,
  read_resistances
)
  if is_reflected then
    return REFLECT
  end
  if is_game_indication_shown or deals_damage or not is_analysed then
    return nil
  end
  local resistances = read_resistances()
  if #resistances == 0 then
    return nil
  end
  local is_immune_to_all = true
  local resists_any = false
  for _, resistance in ipairs(resistances) do
    is_immune_to_all = is_immune_to_all and resistance >= IMMUNE_RESISTANCE
    resists_any = resists_any or resistance > 0
  end
  if is_immune_to_all then
    return INVALID
  end
  return resists_any and HALVED or nil
end

---Plans what to write to an enemy's prediction to draw the looks `select_resistance` chose. Writing nothing when the
---prediction already shows them ends the loop of the game's redraws, each of which calls the hook again.
---@param is_displayed boolean Whether the prediction is displayed (`bDisplay`).
---@param shows_looks boolean Whether it already shows the chosen looks.
---@return boolean sets_looks
---@return boolean sets_display # Whether to set `bDisplay`.
function resist_prediction.plan_draw(is_displayed, shows_looks)
  if not is_displayed then
    return true, true
  end
  return not shows_looks, false
end

---Tells whether a unit shows Reflect as a party member: a party member with Reflect, while a skill it reflects is
---focused. Enemies show theirs through the game's own prediction (`select_resistance`).
---@param relation integer `eRelation` of the unit.
---@param has_reflect boolean
---@param is_skill_reflectable boolean Whether Reflect bounces the focused skill; false while none is focused.
---@return boolean
function resist_prediction.shows_party_member_reflect(relation, has_reflect, is_skill_reflectable)
  return relation == skill_status_effects.RELATION_FRIENDLIES and has_reflect and is_skill_reflectable
end

return resist_prediction
