local mod_log = require("mod_log")

local game_objects = {}

local SKILL_TABLE_PATH = "/Game/Datatable/Skill/DT_SkillData.DT_SkillData"
local SKILL_EFFECT_TABLE_PATH = "/Game/Datatable/Skill/DT_SkillEffectData.DT_SkillEffectData"
local STATUS_EFFECT_ICON_TABLE_PATH =
  "/Game/UI/Common/Unit/Condition/Data/DT_UnitStatusConditionBrush.DT_UnitStatusConditionBrush"
-- The composite table the skill entries' icon brushes search.
local SKILL_ICON_TABLE_PATH = "/Game/Datatable/UI/Skill/CDT_SkillIcon.CDT_SkillIcon"
local STATUS_EFFECT_DATA_ASSET_PATH = "/Game/UI/Common/Unit/Condition/Data/DA_UI_StatusCondition.DA_UI_StatusCondition"
local STATUS_EFFECT_ENUM_PATH = "/Script/mucha.eUnitStatusCondition"
local RESIST_PREDICTION_DATA_ASSET_PATH =
  "/Game/UI/Battle/Skill/Resist/Predict/Data/DA_BtlSkillResistPredict.DA_BtlSkillResistPredict"

-- The functions below cast the result: the paths name DataTables, data assets and the enum, and StaticFindObject is
-- typed as returning a plain UObject.

---@param path string
---@return UObject?
local function find_loaded_object(path)
  local object = StaticFindObject(path)
  if object and object:IsValid() then
    return object
  end
  mod_log.write(path .. " isn't loaded")
  return nil
end

---@return GameDataTable<FSKILL_DATA>?
function game_objects.find_skill_table()
  return find_loaded_object(SKILL_TABLE_PATH) --[[@as GameDataTable<FSKILL_DATA>?]]
end

---@return GameDataTable<FSKILL_EFFECT_DATA>?
function game_objects.find_skill_effect_table()
  return find_loaded_object(SKILL_EFFECT_TABLE_PATH) --[[@as GameDataTable<FSKILL_EFFECT_DATA>?]]
end

---@return GameDataTable<FGameplayTagBrush>?
function game_objects.find_status_effect_icon_table()
  return find_loaded_object(STATUS_EFFECT_ICON_TABLE_PATH) --[[@as GameDataTable<FGameplayTagBrush>?]]
end

---@return GameDataTable<FGameplayTagBrush>?
function game_objects.find_skill_icon_table()
  return find_loaded_object(SKILL_ICON_TABLE_PATH) --[[@as GameDataTable<FGameplayTagBrush>?]]
end

---@return UCPP_DA_UI_StatusCondition?
function game_objects.find_status_effect_data_asset()
  return find_loaded_object(STATUS_EFFECT_DATA_ASSET_PATH) --[[@as UCPP_DA_UI_StatusCondition?]]
end

---@return UEnum?
function game_objects.find_status_effect_enum()
  return find_loaded_object(STATUS_EFFECT_ENUM_PATH) --[[@as UEnum?]]
end

---@return UCPP_DA_BtlSkillResistPredict?
function game_objects.find_resist_prediction_data_asset()
  return find_loaded_object(RESIST_PREDICTION_DATA_ASSET_PATH) --[[@as UCPP_DA_BtlSkillResistPredict?]]
end

return game_objects
