local resist_prediction = {}

-- eResistance's values for "Resisted" and "Immune".
local HALVED = 2
local INVALID = 3
-- A resistance to a status effect is a percentage.
local IMMUNE_RESISTANCE = 100

---Selects how an enemy resists a skill that applies status effects: "Immune" when it's immune to all of them,
---"Resisted" when it resists at least one.
---@param deals_damage boolean
---@param is_analysed boolean Whether the enemy is analysed.
---@param resistances integer[] The enemy's resistances to the skill's status effects.
---@return integer? # `eResistance`; nil when the enemy shows nothing.
function resist_prediction.select_resistance(deals_damage, is_analysed, resistances)
  if deals_damage or not is_analysed or #resistances == 0 then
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

return resist_prediction
