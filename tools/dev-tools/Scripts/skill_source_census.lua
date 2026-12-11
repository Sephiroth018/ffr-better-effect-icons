-- A development census of where the skills whose icon is a status effect icon come from: for each skill, the data
-- sources that name it and whose they are, then the skills by side. The sources' tables are found by their row
-- struct's name among the loaded DataTables, and each one found is logged with its full name.

local dev_log = require("dev_log")
local dev_unreal = require("dev_unreal")
local property_number = require("property_number")
local skill_icon_census = require("skill_icon_census")

local skill_source_census = {}

---Whose a source is: the player's, enemies', or not known.
---@alias SkillSide "player" | "enemy" | "unknown"

---@class UnitCategory
---@field name string
---@field side SkillSide

-- eUnitCategory's values.
---@type table<integer, UnitCategory?>
local UNIT_CATEGORIES = {
  [1] = { name = "Playable", side = "player" },
  [2] = { name = "Enemy", side = "enemy" },
  [3] = { name = "Boss", side = "enemy" },
  [4] = { name = "Vision", side = "unknown" },
  [5] = { name = "Beast", side = "unknown" },
  [6] = { name = "Uncategorized", side = "unknown" },
  [7] = { name = "Test", side = "unknown" },
}
-- The eUnitCategory values whose AI isn't a source: a Vision's AI skills are resonance skills, which the mod leaves
-- alone, or have other sources, and Beasts and summons can't be controlled, so no skill entry of theirs is shown.
local AI_IGNORED_UNIT_CATEGORIES = { [4] = true, [5] = true }
-- eVisionMasteryParameterType's ActiveSkill.
local VISION_MASTERY_ACTIVE_SKILL = 1

---What a census source reads besides its own tables.
---@class SourceContext
---@field unit_category_by_id table<integer, integer?> `eUnitCategory` by unit id.
---@field unit_ids_by_level_param_id table<integer, integer[]?>
---@field record fun(skill_id: integer, label: string, side: SkillSide) Records that the source names the skill.

---A data source that may name skills: a row struct and how to read skill ids from its tables.
---@class SkillSource
---@field row_struct_name string As the struct is named at run time, without the C++ prefix `F`.
---@field collect fun(data_table: UDataTable, context: SourceContext)

---@param array TArray<integer>
---@param description string
---@return integer[]
local function read_ids(array, description)
  local ids = {}
  for _, id in ipairs(dev_unreal.list_elements(array)) do
    ids[#ids + 1] = property_number.read_integer(id, description)
  end
  return ids
end

---@param context SourceContext
---@param unit_id integer
---@return string unit_description The unit's category, for a label.
---@return SkillSide
local function describe_unit(context, unit_id)
  local category_value = context.unit_category_by_id[unit_id]
  if not category_value then
    return "units not in a unit table", "unknown"
  end
  local category = UNIT_CATEGORIES[category_value]
  if not category then
    return ("category %d units"):format(category_value), "unknown"
  end
  return category.name .. " units", category.side
end

---@param context SourceContext
---@param skill_ids integer[]
---@param label string
---@param side SkillSide
local function record_all(context, skill_ids, label, side)
  for _, skill_id in ipairs(skill_ids) do
    context.record(skill_id, label, side)
  end
end

---Records skills a source gives a unit; their side is the unit's.
---@param context SourceContext
---@param skill_ids integer[]
---@param label string
---@param unit_id integer
local function record_for_unit(context, skill_ids, label, unit_id)
  local unit_description, side = describe_unit(context, unit_id)
  record_all(context, skill_ids, ("%s of %s"):format(label, unit_description), side)
end

---@param context SourceContext
---@param init_units TArray<FSaveData_InitUnitData>
---@param label string
local function record_init_units(context, init_units, label)
  for _, init_unit in ipairs(dev_unreal.list_elements(init_units)) do
    local unit_id = property_number.read_integer(init_unit.UnitId, "FSaveData_InitUnitData.UnitId")
    record_for_unit(context, read_ids(init_unit.SkillList, "FSaveData_InitUnitData.SkillList"), label, unit_id)
  end
end

-- The casts in the sources' collect functions are to the table the row struct names.
---@type SkillSource[]
local SOURCES = {
  {
    -- Level-ups: a level list row names the level table of the units whose LevelParamId is its id.
    row_struct_name = "UNIT_LEVEL_PARAMETER_LIST",
    collect = function(data_table, context)
      local level_list = data_table --[[@as GameDataTable<FUNIT_LEVEL_PARAMETER_LIST>]]
      level_list:ForEachRow(function(row_name, row)
        local unit_ids = context.unit_ids_by_level_param_id[property_number.read_integer(row.ID, row_name .. ".ID")]
        if not unit_ids then
          return
        end
        if not row.DataTable:IsValid() then
          dev_log.write(("level list row %s: its level table isn't loaded"):format(row_name))
          return
        end
        local level_table = row.DataTable --[[@as GameDataTable<FUNIT_LEVEL_PARAMETER>]]
        level_table:ForEachRow(function(level_row_name, level_row)
          local skill_ids = read_ids(level_row.AddSkills, level_row_name .. ".AddSkills")
          for _, unit_id in ipairs(unit_ids) do
            record_for_unit(context, skill_ids, "level-ups", unit_id)
          end
        end)
      end)
    end,
  },
  {
    row_struct_name = "SaveData_InitGameData",
    collect = function(data_table, context)
      local init_game_table = data_table --[[@as GameDataTable<FSaveData_InitGameData>]]
      init_game_table:ForEachRow(function(_, row)
        record_init_units(context, row.unitDataList, "starting skills")
      end)
    end,
  },
  {
    row_struct_name = "TalkEventData",
    collect = function(data_table, context)
      local talk_event_table = data_table --[[@as GameDataTable<FTalkEventData>]]
      talk_event_table:ForEachRow(function(_, row)
        record_init_units(context, row.InitUnitDataList, "talk event unit skills")
        for _, settings in ipairs(dev_unreal.list_elements(row.AbilitySettings.UnitSettings)) do
          local unit_id = property_number.read_integer(settings.UnitId, "FTalkEventAbilityUnitSettings.UnitId")
          record_for_unit(
            context,
            read_ids(settings.AddAbilities, "FTalkEventAbilityUnitSettings.AddAbilities"),
            "talk event added abilities",
            unit_id
          )
          record_for_unit(
            context,
            read_ids(settings.UsableActiveAbilities, "FTalkEventAbilityUnitSettings.UsableActiveAbilities"),
            "talk event usable abilities",
            unit_id
          )
        end
      end)
    end,
  },
  {
    row_struct_name = "CONSUMABLES_ITEM_DATA",
    collect = function(data_table, context)
      local item_table = data_table --[[@as GameDataTable<FCONSUMABLES_ITEM_DATA>]]
      item_table:ForEachRow(function(row_name, row)
        context.record(property_number.read_integer(row.SkillId, row_name .. ".SkillId"), "consumable items", "player")
        context.record(
          property_number.read_integer(row.throwSkillData.SkillId, row_name .. ".throwSkillData.SkillId"),
          "thrown consumable items",
          "player"
        )
      end)
    end,
  },
  {
    row_struct_name = "SKILL_FEED_ITEM_DATA",
    collect = function(data_table, context)
      local item_table = data_table --[[@as GameDataTable<FSKILL_FEED_ITEM_DATA>]]
      item_table:ForEachRow(function(row_name, row)
        context.record(property_number.read_integer(row.SkillId, row_name .. ".SkillId"), "skill feed items", "player")
      end)
    end,
  },
  {
    row_struct_name = "SKILL_MIX_ITEM_DATA",
    collect = function(data_table, context)
      local mix_table = data_table --[[@as GameDataTable<FSKILL_MIX_ITEM_DATA>]]
      mix_table:ForEachRow(function(row_name, row)
        context.record(
          property_number.read_integer(row.resultSkillId, row_name .. ".resultSkillId"),
          "skill mixes",
          "player"
        )
      end)
    end,
  },
  {
    row_struct_name = "VISION_MASTERY_DATA",
    collect = function(data_table, context)
      local mastery_table = data_table --[[@as GameDataTable<FVISION_MASTERY_DATA>]]
      mastery_table:ForEachRow(function(row_name, row)
        for _, detail in ipairs(dev_unreal.list_elements(row.detailData)) do
          local parameter_type = property_number.read_integer(detail.parameterType, row_name .. ".parameterType")
          if parameter_type == VISION_MASTERY_ACTIVE_SKILL then
            record_all(context, read_ids(detail.params, row_name .. ".params"), "vision masteries", "player")
          end
        end
      end)
    end,
  },
  {
    row_struct_name = "MAGIC_SWORD_DETAIL_DATA",
    collect = function(data_table, context)
      local magic_sword_table = data_table --[[@as GameDataTable<FMAGIC_SWORD_DETAIL_DATA>]]
      magic_sword_table:ForEachRow(function(row_name, row)
        context.record(
          property_number.read_integer(row.magicSwordSkillId, row_name .. ".magicSwordSkillId"),
          "magic sword skills",
          "player"
        )
        context.record(
          property_number.read_integer(row.acquiredSkillId, row_name .. ".acquiredSkillId"),
          "magic sword acquired skills",
          "player"
        )
      end)
    end,
  },
  {
    row_struct_name = "SKILL_GENERAL_DATA",
    collect = function(data_table, context)
      local general_table = data_table --[[@as GameDataTable<FSKILL_GENERAL_DATA>]]
      general_table:ForEachRow(function(row_name, row)
        ---@type table<string, TArray<integer>>
        local id_lists = {
          normalAttackSkills = row.normalAttackSkills,
          equipperActionVisionSkills = row.equipperActionVisionSkills,
          beastSkillsOfClive = row.beastSkillsOfClive,
          mechaboAttackSkills = row.mechaboAttackSkills,
        }
        for field, id_list in pairs(id_lists) do
          record_all(context, read_ids(id_list, row_name .. "." .. field), "general data " .. field, "unknown")
        end
        ---@type table<string, integer>
        local ids = {
          wActionSkillId = row.wActionSkillId,
          wArmsSkillId = row.wArmsSkillId,
          mimicSkillId = row.mimicSkillId,
          quadraMagicSkillId = row.quadraMagicSkillId,
          twinCounterSkillId = row.twinCounterSkillId,
        }
        for field, id in pairs(ids) do
          context.record(
            property_number.read_integer(id, row_name .. "." .. field),
            "general data " .. field,
            "unknown"
          )
        end
      end)
    end,
  },
  {
    row_struct_name = "BTL_UNIT_AI_PARAMETER",
    collect = function(data_table, context)
      local ai_table = data_table --[[@as GameDataTable<FBTL_UNIT_AI_PARAMETER>]]
      ai_table:ForEachRow(function(row_name, row)
        -- A row's id is its unit's.
        local unit_id = property_number.read_integer(row.ID, row_name .. ".ID")
        local category = context.unit_category_by_id[unit_id]
        if category and AI_IGNORED_UNIT_CATEGORIES[category] then
          return
        end
        ---@param skill_ids integer[]
        local function record_ai_skills(skill_ids)
          record_for_unit(context, skill_ids, "unit AI", unit_id)
        end
        record_ai_skills({
          property_number.read_integer(row.fightSkillId, row_name .. ".fightSkillId"),
          property_number.read_integer(row.chaseSkillId, row_name .. ".chaseSkillId"),
        })
        ---@type table<string, TArray<FBTL_UNIT_AI_SKILL_RAND_DATA>>
        local rand_data_lists = { skillRandData1 = row.skillRandData1, skillRandData2 = row.skillRandData2 }
        for field, rand_data_list in pairs(rand_data_lists) do
          for _, rand_data in ipairs(dev_unreal.list_elements(rand_data_list)) do
            record_ai_skills({ property_number.read_integer(rand_data.SkillId, row_name .. "." .. field) })
          end
        end
        record_ai_skills(read_ids(row.counterSkillIdList, row_name .. ".counterSkillIdList"))
        record_ai_skills(read_ids(row.highRiskSkillIdList, row_name .. ".highRiskSkillIdList"))
      end)
    end,
  },
  {
    row_struct_name = "UNIT_BATTLE_CMD_DATA",
    collect = function(data_table, context)
      local command_table = data_table --[[@as GameDataTable<FUNIT_BATTLE_CMD_DATA>]]
      command_table:ForEachRow(function(row_name, row)
        -- Whose a row is isn't known: the label says what its id would be as a unit id.
        local label = "battle commands, whose id is of "
          .. describe_unit(context, property_number.read_integer(row.ID, row_name .. ".ID"))
        for _, detail in ipairs(dev_unreal.list_elements(row.detailData)) do
          context.record(property_number.read_integer(detail.SkillId, row_name .. ".SkillId"), label, "unknown")
        end
      end)
    end,
  },
  {
    row_struct_name = "SKILL_FIGHT_DATA",
    collect = function(data_table, context)
      local fight_table = data_table --[[@as GameDataTable<FSKILL_FIGHT_DATA>]]
      fight_table:ForEachRow(function(row_name, row)
        local unit_id = property_number.read_integer(row.UnitId, row_name .. ".UnitId")
        record_for_unit(context, read_ids(row.skillIdList, row_name .. ".skillIdList"), "skill fight lists", unit_id)
      end)
    end,
  },
  {
    row_struct_name = "SKILL_LOAD_UNIT_DATA",
    collect = function(data_table, context)
      local load_table = data_table --[[@as GameDataTable<FSKILL_LOAD_UNIT_DATA>]]
      load_table:ForEachRow(function(row_name, row)
        local skill_id = property_number.read_integer(row.LoadSkillId, row_name .. ".LoadSkillId")
        -- What loading a unit for a skill means isn't known: the label names the units' categories only.
        for _, unit_id in ipairs(read_ids(row.LoadUnitIdList, row_name .. ".LoadUnitIdList")) do
          context.record(skill_id, "skill load units, loading " .. describe_unit(context, unit_id), "unknown")
        end
      end)
    end,
  },
}

---Groups the loaded DataTables by their row struct's name and logs the names with their counts.
---@return table<string, UDataTable[]?>
local function group_tables_by_struct_name()
  ---@type table<string, UDataTable[]?>
  local tables_by_struct_name = {}
  local unnamed_count = 0
  -- FindAllOf returns instances of the class it names.
  for _, object in ipairs(FindAllOf("DataTable") or {}) do
    local data_table = object --[[@as UDataTable]]
    local row_struct = data_table.RowStruct
    if row_struct:IsValid() then
      local struct_name = row_struct:GetFName():ToString()
      local tables = tables_by_struct_name[struct_name] or {}
      tables[#tables + 1] = data_table
      tables_by_struct_name[struct_name] = tables
    else
      unnamed_count = unnamed_count + 1
    end
  end
  local struct_names = {}
  for struct_name, tables in pairs(tables_by_struct_name) do
    struct_names[#struct_names + 1] = ("%s %d"):format(struct_name, #tables)
  end
  table.sort(struct_names)
  dev_log.write(
    ("row structs of the loaded DataTables, with their table counts (%d tables without one): %s"):format(
      unnamed_count,
      table.concat(struct_names, ", ")
    )
  )
  return tables_by_struct_name
end

---@param heading string
---@param skill_descriptions string[]
local function log_skill_list(heading, skill_descriptions)
  dev_log.write(("%s: %d: %s"):format(heading, #skill_descriptions, table.concat(skill_descriptions, "; ")))
end

---Logs the census; it reads the game's tables, so it runs on the game thread.
function skill_source_census.run()
  local skills = skill_icon_census.list()
  if not skills then
    return
  end
  ---@type table<integer, true?>
  local is_census_skill = {}
  ---@type table<integer, table<string, SkillSide>>
  local sides_by_skill_id = {}
  for _, skill in ipairs(skills) do
    is_census_skill[skill.id] = true
    sides_by_skill_id[skill.id] = {}
  end
  local tables_by_struct_name = group_tables_by_struct_name()
  ---@type SourceContext
  local context = {
    unit_category_by_id = {},
    unit_ids_by_level_param_id = {},
    record = function(skill_id, label, side)
      -- The sources name every skill; only those of the census are recorded.
      if is_census_skill[skill_id] then
        sides_by_skill_id[skill_id][label] = side
      end
    end,
  }
  for _, unit_table in ipairs(tables_by_struct_name["UNIT_PARAMETER"] or {}) do
    local units = unit_table --[[@as GameDataTable<FUNIT_PARAMETER>]]
    units:ForEachRow(function(row_name, row)
      local unit_id = property_number.read_integer(row.ID, row_name .. ".ID")
      context.unit_category_by_id[unit_id] = property_number.read_integer(row.Category, row_name .. ".Category")
      local level_param_id = property_number.read_integer(row.LevelParamId, row_name .. ".LevelParamId")
      local unit_ids = context.unit_ids_by_level_param_id[level_param_id] or {}
      unit_ids[#unit_ids + 1] = unit_id
      context.unit_ids_by_level_param_id[level_param_id] = unit_ids
    end)
  end
  for _, source in ipairs(SOURCES) do
    local tables = tables_by_struct_name[source.row_struct_name]
    if not tables then
      dev_log.write(("source %s: no table loaded"):format(source.row_struct_name))
    else
      for _, data_table in ipairs(tables) do
        dev_log.write(("source %s: %s"):format(source.row_struct_name, data_table:GetFullName()))
        source.collect(data_table, context)
      end
    end
  end

  -- The skills of each list, described.
  ---@type string[], string[], string[], string[]
  local player_only, enemy_only, both, no_side = {}, {}, {}, {}
  for _, skill in ipairs(skills) do
    local labels = {}
    local has_player, has_enemy = false, false
    for label, side in pairs(sides_by_skill_id[skill.id]) do
      labels[#labels + 1] = ("%s (%s)"):format(label, side)
      has_player = has_player or side == "player"
      has_enemy = has_enemy or side == "enemy"
    end
    table.sort(labels)
    local sources = #labels > 0 and table.concat(labels, ", ") or "no source"
    dev_log.write(("skill %d %s: %s"):format(skill.id, skill.name, sources))
    local description = ("%d %s"):format(skill.id, skill.name)
    if has_player then
      local list = has_enemy and both or player_only
      list[#list + 1] = description
    elseif has_enemy then
      enemy_only[#enemy_only + 1] = description
    else
      -- Its sources of unknown side, if any, which later runs assign.
      no_side[#no_side + 1] = ("%s [%s]"):format(description, sources)
    end
  end
  log_skill_list("player only", player_only)
  log_skill_list("enemy only", enemy_only)
  log_skill_list("player and enemy", both)
  log_skill_list("neither player nor enemy", no_side)
end

return skill_source_census
