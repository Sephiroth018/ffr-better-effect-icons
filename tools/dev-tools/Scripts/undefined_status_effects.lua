local undefined_status_effects = {}

-- eUnitStatusCondition's values fit in a byte.
local MAX_STATUS_EFFECT = 255

---Collects the status effects the enum doesn't define. They include those the mod assigns to its status bar icons,
---which the development tools can't read from the mod's Lua state.
---@param status_effect_enum UEnum
---@return table<integer, true>
function undefined_status_effects.collect(status_effect_enum)
  ---@type table<integer, true>
  local defined_status_effects = {}
  ---@param _ FName
  ---@param value integer
  status_effect_enum:ForEachName(function(_, value)
    defined_status_effects[value] = true
  end)
  ---@type table<integer, true>
  local undefined = {}
  for status_effect = 0, MAX_STATUS_EFFECT do
    if not defined_status_effects[status_effect] then
      undefined[status_effect] = true
    end
  end
  return undefined
end

return undefined_status_effects
