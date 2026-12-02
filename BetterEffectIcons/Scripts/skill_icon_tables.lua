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
local NO_TAG = "None"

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

---@param skill_icon_table GameDataTable<FGameplayTagBrush>
---@return FVector2D?
local function find_generic_icon_size(skill_icon_table)
  local size = nil
  skill_icon_table:ForEachRow(function(_, row)
    if row.Tag.TagName:ToString() == skill_icon_tag.GENERIC_BUFF_ICON_TAG then
      -- A copy: the row's struct is a reference into the table, which copying rows into changes.
      size = { X = row.Brush.ImageSize.X, Y = row.Brush.ImageSize.Y }
      return true
    end
  end)
  return size
end

---Copies the status effect icon rows the skill icon table lacks, drawn at the generic icon's size.
---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@param skill_icon_table GameDataTable<FGameplayTagBrush>
---@param generic_icon_size FVector2D
---@return integer # The number of copied rows.
local function copy_status_effect_icon_rows(status_effect_icon_table, skill_icon_table, generic_icon_size)
  local copied_count = 0
  status_effect_icon_table:ForEachRow(function(_, row)
    local row_name = COPIED_ROW_NAME_PREFIX .. row.Tag.TagName:ToString()
    if not skill_icon_table:FindRow(row_name) then
      skill_icon_table:AddRow(row_name, row)
      local copy = assert(skill_icon_table:FindRow(row_name), row_name .. " is missing after AddRow")
      copy.Brush.ImageSize.X = generic_icon_size.X
      copy.Brush.ImageSize.Y = generic_icon_size.Y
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

---@param data_asset UCPP_DA_UI_StatusCondition
---@param skills SkillStatusEffects[]
---@return table<integer, string> # A status effect without an icon tag is absent.
local function map_icon_tag_by_status_effect(data_asset, skills)
  local icon_tag_by_status_effect = {}
  for _, skill in ipairs(skills) do
    for _, status_effect in ipairs(skill.status_effects) do
      if icon_tag_by_status_effect[status_effect] == nil then
        icon_tag_by_status_effect[status_effect] =
          data_asset:GetStatusConditionProperty(status_effect).IconTag.TagName:ToString()
      end
    end
  end
  for status_effect, icon_tag in pairs(icon_tag_by_status_effect) do
    if icon_tag == NO_TAG then
      icon_tag_by_status_effect[status_effect] = nil
    end
  end
  return icon_tag_by_status_effect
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
  local generic_icon_size = find_generic_icon_size(skill_icon_table)
  if not generic_icon_size then
    log(SKILL_ICON_TABLE_PATH .. " has no row for " .. skill_icon_tag.GENERIC_BUFF_ICON_TAG .. "; nothing changed")
    return
  end

  local copied_count = copy_status_effect_icon_rows(status_effect_icon_table, skill_icon_table, generic_icon_size)
  local skills = list_skill_status_effects(skill_table, map_status_effect_by_effect_id(skill_effect_table))
  local icon_tag_by_status_effect = map_icon_tag_by_status_effect(data_asset, skills)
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
