local game_objects = require("game.game_objects")
local property_number = require("property_number")
local resist_prediction = require("resist_prediction")
local skill_status_effects = require("skill_status_effects")

local skill_tables = {}

---A skill: its row's name in the skill table, its id, whether it deals damage, whether Reflect bounces it and the
---status effects it applies by who gets them. Plain values only, so it holds no row handle past an apply.
---@class Skill
---@field row_name string
---@field id integer
---@field deals_damage boolean
---@field is_reflectable boolean
---@field status_effects SkillStatusEffects

---Maps each effect's id to its status effect, none included.
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@return table<integer, integer>
function skill_tables.map_status_effect_by_effect_id(skill_effect_table)
  local status_effect_by_effect_id = {}
  skill_effect_table:ForEachRow(function(row_name, row)
    status_effect_by_effect_id[property_number.read_integer(row.ID, row_name .. ".ID")] =
      property_number.read_integer(row.statusCondition, row_name .. ".statusCondition")
  end)
  return status_effect_by_effect_id
end

---Reads a skill's bundle entries in slot order.
---@param row FSKILL_DATA
---@param row_name string The row's name, for errors.
---@return SkillEffectBundleEntry[]
function skill_tables.read_bundle_entries(row, row_name)
  ---@type SkillEffectBundleEntry[]
  local entries = {}
  row.effectBundleList:ForEach(function(_, element)
    local bundle = element:get() --[[@as FSKILL_EFFECT_BUNDLE]]
    entries[#entries + 1] = {
      effect_id = property_number.read_integer(bundle.effectId, row_name .. ".effectId"),
      target_type = property_number.read_integer(bundle.TargetType, row_name .. ".TargetType"),
      target_relation = property_number.read_integer(bundle.targetRelation, row_name .. ".targetRelation"),
    }
  end)
  return entries
end

---Lists every skill with what the mod reads about it.
---@param skill_table GameDataTable<FSKILL_DATA>
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param skipped_status_effects table<integer, true>
---@return Skill[]
function skill_tables.list(skill_table, skill_effect_table, skipped_status_effects)
  local status_effect_by_effect_id = skill_tables.map_status_effect_by_effect_id(skill_effect_table)
  local skills = {}
  skill_table:ForEachRow(function(row_name, row)
    local own_status_effect = property_number.read_integer(row.statusCondition, row_name .. ".statusCondition")
    skills[#skills + 1] = {
      row_name = row_name,
      id = property_number.read_integer(row.ID, row_name .. ".ID"),
      -- eSkillDamageCalcType 0 is a skill that deals no damage.
      deals_damage = property_number.read_integer(row.damageCalcType, row_name .. ".damageCalcType") ~= 0,
      is_reflectable = resist_prediction.is_reflectable(
        property_number.read_integer(row.skillAttrType, row_name .. ".skillAttrType"),
        row.isReflectPenetration
      ),
      status_effects = skill_status_effects.list_status_effects(
        own_status_effect,
        skill_tables.read_bundle_entries(row, row_name),
        status_effect_by_effect_id,
        skipped_status_effects
      ),
    }
  end)
  return skills
end

---Finds a skill's row; a skill comes from the table, so a missing row is an error.
---@param skill_table GameDataTable<FSKILL_DATA>
---@param skill Skill
---@return FSKILL_DATA
function skill_tables.find_row(skill_table, skill)
  local row = skill_table:FindRow(skill.row_name)
  if not row then
    error(("skill %d's row %s is missing from the skill table"):format(skill.id, skill.row_name))
  end
  return row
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
