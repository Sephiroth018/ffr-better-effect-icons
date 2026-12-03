local game_objects = require("game_objects")
local property_number = require("property_number")
local resist_prediction = require("resist_prediction")
local skill_status_effects = require("skill_status_effects")

local skill_tables = {}

---A skill row, its id, whether it deals damage, whether Reflect bounces it and the status effects it applies, in
---selection order.
---@class Skill
---@field row FSKILL_DATA
---@field id integer
---@field deals_damage boolean
---@field is_reflectable boolean
---@field status_effects integer[]

---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@return table<integer, integer>
local function map_status_effect_by_effect_id(skill_effect_table)
  local status_effect_by_effect_id = {}
  skill_effect_table:ForEachRow(function(row_name, row)
    status_effect_by_effect_id[property_number.read_integer(row.ID, row_name .. ".ID")] =
      property_number.read_integer(row.statusCondition, row_name .. ".statusCondition")
  end)
  return status_effect_by_effect_id
end

---Lists every skill with what the mod reads about it.
---@param skill_table GameDataTable<FSKILL_DATA>
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param skipped_status_effects table<integer, true>
---@return Skill[]
function skill_tables.list(skill_table, skill_effect_table, skipped_status_effects)
  local status_effect_by_effect_id = map_status_effect_by_effect_id(skill_effect_table)
  local skills = {}
  skill_table:ForEachRow(function(row_name, row)
    local effect_ids = {}
    row.effectBundleList:ForEach(function(_, element)
      local bundle = element:get() --[[@as FSKILL_EFFECT_BUNDLE]]
      effect_ids[#effect_ids + 1] = property_number.read_integer(bundle.effectId, row_name .. ".effectId")
    end)
    local own_status_effect = property_number.read_integer(row.statusCondition, row_name .. ".statusCondition")
    skills[#skills + 1] = {
      row = row,
      id = property_number.read_integer(row.ID, row_name .. ".ID"),
      -- eSkillDamageCalcType 0 is a skill that deals no damage.
      deals_damage = property_number.read_integer(row.damageCalcType, row_name .. ".damageCalcType") ~= 0,
      is_reflectable = resist_prediction.is_reflectable(
        property_number.read_integer(row.skillAttrType, row_name .. ".skillAttrType"),
        row.isReflectPenetration
      ),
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

---Lists every skill with what the mod reads about it, from the game's loaded tables.
---@param skipped_status_effects table<integer, true>
---@return Skill[]? # nil when a table isn't loaded.
function skill_tables.list_from_loaded_tables(skipped_status_effects)
  local skill_table = game_objects.find_skill_table()
  local skill_effect_table = game_objects.find_skill_effect_table()
  if not (skill_table and skill_effect_table) then
    return nil
  end
  return skill_tables.list(skill_table, skill_effect_table, skipped_status_effects)
end

return skill_tables
