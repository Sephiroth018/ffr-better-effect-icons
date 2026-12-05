-- A development census of who a skill's status effects target: the targets of the effect bundle entries that apply a
-- status effect, the skills whose entries apply status effects to different targets, and how many skills have a status
-- effect of their own.

local dev_log = require("dev_log")
local game_objects = require("game_objects")
local property_number = require("property_number")
local skill_status_effects = require("skill_status_effects")
local skill_tables = require("skill_tables")
local undefined_status_effects = require("undefined_status_effects")

local skill_effect_census = {}

---A skill's effect bundle entry whose effect applies a status effect the enum defines.
---@class CensusEntry
---@field effect_id integer
---@field status_effect integer `eUnitStatusCondition`.
---@field target_type integer `eSkillTargetType`.
---@field target_relation integer `eRelation`.

---A pair of an entry's target type and relation, with the number of entries that have it.
---@class CensusTargetCount
---@field target_type integer
---@field target_relation integer
---@field count integer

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

---@param status_effect integer?
---@param undefined table<integer, true>
---@return boolean
local function is_defined_status_effect(status_effect, undefined)
  return status_effect ~= nil
    and status_effect ~= skill_status_effects.NO_STATUS_EFFECT
    and not undefined[status_effect]
end

---@param skill Skill
---@param status_effect_by_effect_id table<integer, integer>
---@param undefined table<integer, true>
---@return CensusEntry[]
local function list_entries(skill, status_effect_by_effect_id, undefined)
  local entries = {}
  skill.row.effectBundleList:ForEach(function(_, element)
    local bundle = element:get() --[[@as FSKILL_EFFECT_BUNDLE]]
    local effect_id = property_number.read_integer(bundle.effectId, "FSKILL_EFFECT_BUNDLE.effectId")
    -- An unused slot's id, -1, names no effect.
    local status_effect = status_effect_by_effect_id[effect_id]
    if is_defined_status_effect(status_effect, undefined) then
      entries[#entries + 1] = {
        effect_id = effect_id,
        status_effect = status_effect,
        target_type = property_number.read_integer(bundle.TargetType, "FSKILL_EFFECT_BUNDLE.TargetType"),
        target_relation = property_number.read_integer(bundle.targetRelation, "FSKILL_EFFECT_BUNDLE.targetRelation"),
      }
    end
  end)
  return entries
end

---@param entry CensusEntry
---@return string
local function describe_target(entry)
  return ("target type %d, relation %d"):format(entry.target_type, entry.target_relation)
end

---@param entries CensusEntry[]
---@return boolean
local function has_different_targets(entries)
  ---@type string?
  local first_target
  for _, entry in ipairs(entries) do
    local target = describe_target(entry)
    first_target = first_target or target
    if target ~= first_target then
      return true
    end
  end
  return false
end

---@param entries_by_skill table<Skill, CensusEntry[]>
---@param skills Skill[]
local function log_target_counts(entries_by_skill, skills)
  ---@type table<string, CensusTargetCount>
  local count_by_target = {}
  ---@type CensusTargetCount[]
  local counts = {}
  for _, skill in ipairs(skills) do
    for _, entry in ipairs(entries_by_skill[skill]) do
      local target = describe_target(entry)
      local count = count_by_target[target]
      if not count then
        count = { target_type = entry.target_type, target_relation = entry.target_relation, count = 0 }
        count_by_target[target] = count
        counts[#counts + 1] = count
      end
      count.count = count.count + 1
    end
  end
  table.sort(counts, function(a, b)
    if a.target_type ~= b.target_type then
      return a.target_type < b.target_type
    end
    return a.target_relation < b.target_relation
  end)
  dev_log.write("bundle entries with a status effect, by target type and relation:")
  for _, count in ipairs(counts) do
    dev_log.write(
      ("target type %d, relation %d: %d entries"):format(count.target_type, count.target_relation, count.count)
    )
  end
end

---@param entries_by_skill table<Skill, CensusEntry[]>
---@param skills Skill[]
local function log_skills_with_different_targets(entries_by_skill, skills)
  ---@type Skill[]
  local mixed_skills = {}
  for _, skill in ipairs(skills) do
    if has_different_targets(entries_by_skill[skill]) then
      mixed_skills[#mixed_skills + 1] = skill
    end
  end
  table.sort(mixed_skills, function(a, b)
    return a.id < b.id
  end)
  dev_log.write(("skills whose status effects go to different targets: %d"):format(#mixed_skills))
  for _, skill in ipairs(mixed_skills) do
    local entry_descriptions = {}
    for _, entry in ipairs(entries_by_skill[skill]) do
      entry_descriptions[#entry_descriptions + 1] = ("effect %d, status effect %d, %s"):format(
        entry.effect_id,
        entry.status_effect,
        describe_target(entry)
      )
    end
    dev_log.write(
      ("skill %d %s, %s: %s"):format(
        skill.id,
        skill.row.Name:ToString(),
        skill.deals_damage and "deals damage" or "deals no damage",
        table.concat(entry_descriptions, "; ")
      )
    )
  end
end

---@param entries_by_skill table<Skill, CensusEntry[]>
---@param skills Skill[]
---@param undefined table<integer, true>
local function log_own_status_effect_counts(entries_by_skill, skills, undefined)
  local own_count, own_and_entries_count = 0, 0
  for _, skill in ipairs(skills) do
    local own_status_effect = property_number.read_integer(skill.row.statusCondition, "FSKILL_DATA.statusCondition")
    if is_defined_status_effect(own_status_effect, undefined) then
      own_count = own_count + 1
      if #entries_by_skill[skill] > 0 then
        own_and_entries_count = own_and_entries_count + 1
      end
    end
  end
  dev_log.write(
    ("skills with a status effect of their own: %d, of which with entries with a status effect: %d"):format(
      own_count,
      own_and_entries_count
    )
  )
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
  local skills = skill_tables.list(skill_table, skill_effect_table, undefined)
  local status_effect_by_effect_id = map_status_effect_by_effect_id(skill_effect_table)
  ---@type table<Skill, CensusEntry[]>
  local entries_by_skill = {}
  for _, skill in ipairs(skills) do
    entries_by_skill[skill] = list_entries(skill, status_effect_by_effect_id, undefined)
  end
  log_target_counts(entries_by_skill, skills)
  log_skills_with_different_targets(entries_by_skill, skills)
  log_own_status_effect_counts(entries_by_skill, skills, undefined)
end

return skill_effect_census
