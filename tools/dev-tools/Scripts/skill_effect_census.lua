-- A development census of who a skill's status effects target: the targets of the effect bundle entries that apply a
-- status effect, the skills whose entries apply status effects to different targets, and the skills with a status effect
-- of their own, listing those that also have entries with one.

local dev_log = require("dev_log")
local game_objects = require("game.game_objects")
local property_number = require("property_number")
local skill_status_effects = require("skill_status_effects")
local skill_tables = require("game.skill_tables")
local undefined_status_effects = require("undefined_status_effects")

local skill_effect_census = {}

-- eRelation's values are below it, so a target type and relation pair maps to target type * this + relation.
local TARGET_KEY_FACTOR = 10

---A skill's effect bundle entry whose effect applies a status effect the enum defines.
---@class CensusEntry: SkillEffectBundleEntry
---@field status_effect integer `eUnitStatusCondition`.

---A skill with its entries that apply a status effect the enum defines.
---@class CensusSkill
---@field skill Skill
---@field row FSKILL_DATA
---@field entries CensusEntry[]

---@param row FSKILL_DATA
---@param row_name string
---@param status_effect_by_effect_id table<integer, integer?>
---@param undefined table<integer, true>
---@return CensusEntry[]
local function list_entries(row, row_name, status_effect_by_effect_id, undefined)
  ---@type CensusEntry[]
  local entries = {}
  for _, entry in ipairs(skill_tables.read_bundle_entries(row, row_name)) do
    -- An unused slot's id, -1, names no effect.
    local status_effect = status_effect_by_effect_id[entry.effect_id]
    if status_effect and skill_status_effects.is_listed(status_effect, undefined) then
      entries[#entries + 1] = {
        effect_id = entry.effect_id,
        status_effect = status_effect,
        target_type = entry.target_type,
        target_relation = entry.target_relation,
      }
    end
  end
  return entries
end

---@param entries CensusEntry[]
---@return boolean
local function has_different_targets(entries)
  local first = entries[1]
  if not first then
    return false
  end
  for _, entry in ipairs(entries) do
    if entry.target_type ~= first.target_type or entry.target_relation ~= first.target_relation then
      return true
    end
  end
  return false
end

---@param census_skills CensusSkill[]
local function log_target_counts(census_skills)
  ---@type table<integer, integer>
  local count_by_target_key = {}
  for _, census_skill in ipairs(census_skills) do
    for _, entry in ipairs(census_skill.entries) do
      if entry.target_relation >= TARGET_KEY_FACTOR then
        error(("effect %d has relation %d, beyond eRelation"):format(entry.effect_id, entry.target_relation))
      end
      local target_key = entry.target_type * TARGET_KEY_FACTOR + entry.target_relation
      count_by_target_key[target_key] = (count_by_target_key[target_key] or 0) + 1
    end
  end
  local target_keys = {}
  for target_key in pairs(count_by_target_key) do
    target_keys[#target_keys + 1] = target_key
  end
  table.sort(target_keys)
  dev_log.write("bundle entries with a status effect, by target type and relation:")
  for _, target_key in ipairs(target_keys) do
    dev_log.write(
      ("target type %d, relation %d: %d entries"):format(
        target_key // TARGET_KEY_FACTOR,
        target_key % TARGET_KEY_FACTOR,
        count_by_target_key[target_key]
      )
    )
  end
end

---@param census_skill CensusSkill
---@return string
local function describe_skill(census_skill)
  local skill = census_skill.skill
  return ("skill %d %s, %s"):format(
    skill.id,
    census_skill.row.Name:ToString(),
    skill.deals_damage and "deals damage" or "deals no damage"
  )
end

---@param entries CensusEntry[]
---@return string
local function describe_entries(entries)
  local entry_descriptions = {}
  for _, entry in ipairs(entries) do
    entry_descriptions[#entry_descriptions + 1] = ("effect %d, status effect %d, target type %d, relation %d"):format(
      entry.effect_id,
      entry.status_effect,
      entry.target_type,
      entry.target_relation
    )
  end
  return table.concat(entry_descriptions, "; ")
end

---@param census_skills CensusSkill[]
local function log_skills_with_different_targets(census_skills)
  ---@type CensusSkill[]
  local mixed_skills = {}
  for _, census_skill in ipairs(census_skills) do
    if has_different_targets(census_skill.entries) then
      mixed_skills[#mixed_skills + 1] = census_skill
    end
  end
  dev_log.write(("skills whose status effects go to different targets: %d"):format(#mixed_skills))
  for _, census_skill in ipairs(mixed_skills) do
    dev_log.write(("%s: %s"):format(describe_skill(census_skill), describe_entries(census_skill.entries)))
  end
end

---@param census_skills CensusSkill[]
---@param undefined table<integer, true>
local function log_skills_with_own_status_effect(census_skills, undefined)
  local own_count = 0
  ---@type CensusSkill[]
  local own_and_entries_skills = {}
  for _, census_skill in ipairs(census_skills) do
    local own_status_effect =
      property_number.read_integer(census_skill.row.statusCondition, "FSKILL_DATA.statusCondition")
    if skill_status_effects.is_listed(own_status_effect, undefined) then
      own_count = own_count + 1
      if #census_skill.entries > 0 then
        own_and_entries_skills[#own_and_entries_skills + 1] = census_skill
      end
    end
  end
  dev_log.write(
    ("skills with a status effect of their own: %d, of which with entries with a status effect: %d"):format(
      own_count,
      #own_and_entries_skills
    )
  )
  for _, census_skill in ipairs(own_and_entries_skills) do
    local row = census_skill.row
    dev_log.write(
      ("%s, own status effect %d, target type %d, default relation %d: %s"):format(
        describe_skill(census_skill),
        property_number.read_integer(row.statusCondition, "FSKILL_DATA.statusCondition"),
        property_number.read_integer(row.TargetType, "FSKILL_DATA.TargetType"),
        property_number.read_integer(row.defaultTargetRelation, "FSKILL_DATA.defaultTargetRelation"),
        describe_entries(census_skill.entries)
      )
    )
  end
end

---Logs the census; it reads the game's tables, so it runs on the game thread.
function skill_effect_census.run()
  local skill_table = game_objects.find_skill_table()
  local skill_effect_table = game_objects.find_skill_effect_table()
  local status_effect_enum = game_objects.find_status_effect_enum()
  if not (skill_table and skill_effect_table and status_effect_enum) then
    dev_log.write("census skipped: a table or the status effect enum isn't loaded")
    return
  end
  -- The undefined status effects include those the mod assigns to its status bar icons.
  local undefined = undefined_status_effects.collect(status_effect_enum)
  local status_effect_by_effect_id = skill_tables.map_status_effect_by_effect_id(skill_effect_table)
  ---@type CensusSkill[]
  local census_skills = {}
  for _, skill in ipairs(skill_tables.list(skill_table, skill_effect_table, undefined)) do
    local row = skill_tables.find_row(skill_table, skill)
    census_skills[#census_skills + 1] =
      { skill = skill, row = row, entries = list_entries(row, skill.row_name, status_effect_by_effect_id, undefined) }
  end
  table.sort(census_skills, function(a, b)
    return a.skill.id < b.skill.id
  end)
  log_target_counts(census_skills)
  log_skills_with_different_targets(census_skills)
  log_skills_with_own_status_effect(census_skills, undefined)
end

return skill_effect_census
