local skill_icon_tag = require("skill_icon_tag")

local skill_icon_tables = {}

local SKILL_TABLE_PATH = "/Game/Datatable/Skill/DT_SkillData.DT_SkillData"
local SKILL_EFFECT_TABLE_PATH = "/Game/Datatable/Skill/DT_SkillEffectData.DT_SkillEffectData"
local STATUS_EFFECT_ICON_TABLE_PATH =
  "/Game/UI/Common/Unit/Condition/Data/DT_UnitStatusConditionBrush.DT_UnitStatusConditionBrush"
-- The composite table the skill entries' icon brushes search.
local SKILL_ICON_TABLE_PATH = "/Game/Datatable/UI/Skill/CDT_SkillIcon.CDT_SkillIcon"
local STATUS_EFFECT_DATA_ASSET_PATH = "/Game/UI/Common/Unit/Condition/Data/DA_UI_StatusCondition.DA_UI_StatusCondition"

local COPIED_ROW_NAME_PREFIX = "BetterEffectIcons_"
-- The share of a status effect texture cropped off each edge, so that its badge, which spans about half of the
-- texture, shows at about the size of the game's skill icons.
local STATUS_EFFECT_ICON_CROP = 0.10

---A skill row and the status effects it applies, in selection order.
---@class SkillStatusEffects
---@field row FSKILL_DATA
---@field status_effects integer[]

---@param message string
local function log(message)
  print("[BetterEffectIcons] " .. message .. "\n")
end

---@param path string
---@return UObject?
local function find_loaded_object(path)
  local object = StaticFindObject(path)
  if object and object:IsValid() then
    return object
  end
  log(path .. " isn't loaded")
  return nil
end

---@param value any A number read from a game property.
---@param description string
---@return integer
local function read_integer(value, description)
  if math.type(value) ~= "integer" then
    error(("%s reads as %s, not as an integer"):format(description, tostring(value)))
  end
  return value
end

---Copies the status effect icon rows the skill icon table lacks, with their icons cropped.
---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@param skill_icon_table GameDataTable<FGameplayTagBrush>
---@return integer # The number of copied rows.
local function copy_status_effect_icon_rows(status_effect_icon_table, skill_icon_table)
  local copied_count = 0
  status_effect_icon_table:ForEachRow(function(_, row)
    local row_name = COPIED_ROW_NAME_PREFIX .. row.Tag.TagName:ToString()
    if not skill_icon_table:FindRow(row_name) then
      skill_icon_table:AddRow(row_name, row)
      local copied_row = skill_icon_table:FindRow(row_name)
      if not copied_row then
        error(row_name .. " is missing from the skill icon table right after it was added")
      end
      -- Written through the full path from the row, the form confirmed to change the row in place.
      copied_row.Brush.UVRegion.min.X = STATUS_EFFECT_ICON_CROP
      copied_row.Brush.UVRegion.min.Y = STATUS_EFFECT_ICON_CROP
      copied_row.Brush.UVRegion.max.X = 1 - STATUS_EFFECT_ICON_CROP
      copied_row.Brush.UVRegion.max.Y = 1 - STATUS_EFFECT_ICON_CROP
      copied_row.Brush.UVRegion.bIsValid = true
      copied_count = copied_count + 1
    end
  end)
  return copied_count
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

---@param skill_table GameDataTable<FSKILL_DATA>
---@param status_effect_by_effect_id table<integer, integer>
---@return SkillStatusEffects[]
local function list_skill_status_effects(skill_table, status_effect_by_effect_id)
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
      status_effects = skill_icon_tag.list_status_effects(own_status_effect, effect_ids, status_effect_by_effect_id),
    }
  end)
  return skills
end

---Copies the status effect icons into the skill icon table and gives every skill with a generic icon its status
---effect's icon. Changes nothing when a table or the data asset isn't loaded; safe to run any number of times.
function skill_icon_tables.apply_status_effect_icons()
  -- The paths name DataTables and the data asset; StaticFindObject is typed as returning a plain UObject.
  local skill_table = find_loaded_object(SKILL_TABLE_PATH) --[[@as GameDataTable<FSKILL_DATA>?]]
  local skill_effect_table = find_loaded_object(SKILL_EFFECT_TABLE_PATH) --[[@as GameDataTable<FSKILL_EFFECT_DATA>?]]
  local status_effect_icon_table = find_loaded_object(STATUS_EFFECT_ICON_TABLE_PATH) --[[@as GameDataTable<FGameplayTagBrush>?]]
  local skill_icon_table = find_loaded_object(SKILL_ICON_TABLE_PATH) --[[@as GameDataTable<FGameplayTagBrush>?]]
  local data_asset = find_loaded_object(STATUS_EFFECT_DATA_ASSET_PATH) --[[@as UCPP_DA_UI_StatusCondition?]]
  if not (skill_table and skill_effect_table and status_effect_icon_table and skill_icon_table and data_asset) then
    log("nothing changed")
    return
  end

  local copied_count = copy_status_effect_icon_rows(status_effect_icon_table, skill_icon_table)
  local skills = list_skill_status_effects(skill_table, map_status_effect_by_effect_id(skill_effect_table))
  local icon_tag_by_status_effect = skill_icon_tag.map_icon_tag_by_status_effect(skills, function(status_effect)
    return data_asset:GetStatusConditionProperty(status_effect).IconTag.TagName:ToString()
  end)
  local changed_count = 0
  for _, skill in ipairs(skills) do
    local icon_tag = skill_icon_tag.select_status_effect_icon_tag(
      skill.row.SkillIcon.TagName:ToString(),
      skill.status_effects,
      icon_tag_by_status_effect
    )
    if icon_tag then
      skill.row.SkillIcon.TagName = FName(icon_tag)
      changed_count = changed_count + 1
    end
  end
  log(("copied %d icon rows, changed the icon of %d of %d skills"):format(copied_count, changed_count, #skills))
end

return skill_icon_tables
