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
-- Loads only with a battle.
local RESIST_PREDICTION_APPEARANCE_CLASS_PATH =
  "/Game/UI/Battle/Skill/Resist/Predict/Widget/WBP_BtlSkillResistPredictAppearance.WBP_BtlSkillResistPredictAppearance_C"
local WIDGET_BLUEPRINT_LIBRARY_PATH = "/Script/UMG.Default__WidgetBlueprintLibrary"
-- The class names of an enemy's prediction widget and a unit's layout.
game_objects.PREDICTION_WIDGET_CLASS_NAME = "WBP_BtlSkillResistPredict_C"
local UNIT_LAYOUT_CLASS_NAME = "WBP_Btl_UnitUILayout_C"

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect integer `eUnitStatusCondition`.
---@return string # `None` for a status effect without an icon.
function game_objects.read_status_effect_icon_tag(data_asset, status_effect)
  return data_asset:GetStatusConditionProperty(status_effect).IconTag.TagName:ToString()
end

-- The functions below cast the result: the paths name DataTables, data assets, the enum, a class and a default
-- object, and StaticFindObject is typed as returning a plain UObject.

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

---@return UClass? # The class of `UWBP_BtlSkillResistPredictAppearance_C`.
function game_objects.find_resist_prediction_appearance_class()
  return find_loaded_object(RESIST_PREDICTION_APPEARANCE_CLASS_PATH) --[[@as UClass?]]
end

---@return UWidgetBlueprintLibrary?
function game_objects.find_widget_blueprint_library()
  return find_loaded_object(WIDGET_BLUEPRINT_LIBRARY_PATH) --[[@as UWidgetBlueprintLibrary?]]
end

-- The functions below cast the result: FindAllOf returns instances of the class it names. It returns nil outside a
-- battle, which isn't logged.

---@return UWBP_BtlSkillResistPredict_C[]?
function game_objects.find_prediction_widgets()
  return FindAllOf(game_objects.PREDICTION_WIDGET_CLASS_NAME) --[[@as UWBP_BtlSkillResistPredict_C[]?]]
end

---@return UWBP_Btl_UnitUILayout_C[]?
function game_objects.find_unit_layouts()
  return FindAllOf(UNIT_LAYOUT_CLASS_NAME) --[[@as UWBP_Btl_UnitUILayout_C[]?]]
end

return game_objects
