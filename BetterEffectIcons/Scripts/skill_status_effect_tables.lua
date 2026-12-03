local skill_status_effects = require("skill_status_effects")

local skill_status_effect_tables = {}

---A skill row and the status effects it applies, in selection order.
---@class SkillStatusEffects
---@field row FSKILL_DATA
---@field status_effects integer[]

---@param value any A number read from a game property.
---@param description string
---@return integer
local function read_integer(value, description)
  if math.type(value) ~= "integer" then
    error(("%s reads as %s, not as an integer"):format(description, tostring(value)))
  end
  return value
end

---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@return table<integer, integer>
local function map_status_effect_by_effect_id(skill_effect_table)
  local status_effect_by_effect_id = {}
  skill_effect_table:ForEachRow(function(row_name, row)
    status_effect_by_effect_id[read_integer(row.ID, row_name .. ".ID")] =
      read_integer(row.statusCondition, row_name .. ".statusCondition")
  end)
  return status_effect_by_effect_id
end

---Lists every skill with the status effects it applies.
---@param skill_table GameDataTable<FSKILL_DATA>
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param skipped_status_effects table<integer, true>
---@return SkillStatusEffects[]
function skill_status_effect_tables.list(skill_table, skill_effect_table, skipped_status_effects)
  local status_effect_by_effect_id = map_status_effect_by_effect_id(skill_effect_table)
  local skills = {}
  skill_table:ForEachRow(function(row_name, row)
    local effect_ids = {}
    row.effectBundleList:ForEach(function(_, element)
      local bundle = element:get() --[[@as FSKILL_EFFECT_BUNDLE]]
      effect_ids[#effect_ids + 1] = read_integer(bundle.effectId, row_name .. ".effectId")
    end)
    local own_status_effect = read_integer(row.statusCondition, row_name .. ".statusCondition")
    skills[#skills + 1] = {
      row = row,
      status_effects = skill_status_effects.list_status_effects(
        own_status_effect,
        effect_ids,
        status_effect_by_effect_id,
        skipped_status_effects
      ),
    }
  end)
  return skills
end

return skill_status_effect_tables
