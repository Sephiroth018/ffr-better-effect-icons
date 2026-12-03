local game_objects = require("game_objects")
local mod_log = require("mod_log")
local property_number = require("property_number")
local resist_prediction = require("resist_prediction")

local resist_prediction_widgets = {}

-- The game calls it on every change of the focused skill.
local SET_PROPERTY_FUNCTION_PATH =
  "/Game/UI/Battle/Skill/Resist/Predict/Widget/WBP_BtlSkillResistPredictAppearance.WBP_BtlSkillResistPredictAppearance_C:SetProperty"
-- Created with every prediction widget, which loads only with a battle.
local VIEW_MODEL_CLASS_PATH = "/Script/mucha.CPP_VM_BtlSkillResistPredict"
-- Names a key of the data asset's map in the integer check's error.
local TYPE_PROPERTY_MAP_KEY_DESCRIPTION = "a key of DA_BtlSkillResistPredict.TypePropertyMap"
-- eUnitStatusCondition's value for Reflect.
local REFLECT_STATUS_EFFECT = 32

-- Whether the hook on SetProperty is registered; RegisterHook would add a second hook on a second call.
local is_hook_registered = false
-- The skills by id, from the last apply: reading the skill table on every focus change would be too slow.
---@type table<integer, Skill>
local skill_by_id = {}

---@param data_asset UCPP_DA_BtlSkillResistPredict
---@param resistance integer `eResistance`.
---@return FUISkillResistPredictProperty
local function find_predict_property(data_asset, resistance)
  ---@type FUISkillResistPredictProperty?
  local predict_property = nil
  data_asset.TypePropertyMap:ForEach(function(key, value)
    if property_number.read_integer(key:get(), TYPE_PROPERTY_MAP_KEY_DESCRIPTION) == resistance then
      predict_property = value:get() --[[@as FUISkillResistPredictProperty]]
      return true
    end
  end)
  if not predict_property then
    error(("DA_BtlSkillResistPredict has no looks for eResistance %d"):format(resistance))
  end
  return predict_property
end

---Tells whether the view model already shows the looks, by their texture: two UE4SS objects of the same texture
---aren't equal.
---@param view_model UCPP_VM_BtlSkillResistPredict
---@param predict_property FUISkillResistPredictProperty
---@return boolean
local function shows_predict_property(view_model, predict_property)
  local texture = view_model.PredictProperty.Texture
  return texture:IsValid() and texture:GetAddress() == predict_property.Texture:GetAddress()
end

---Shows the enemy's Reflect of the focused skill, over the game's own indication, or its resistance to the skill's
---status effects, when the game shows nothing.
---@param widget UWBP_BtlSkillResistPredict_C
local function show_resist_prediction(widget)
  if not widget:IsValid() then
    return
  end
  -- The widget in the widget class's own tree has no view model.
  local view_model = widget.VM_BtlSkillResistPredict
  if not (view_model and view_model:IsValid()) then
    return
  end
  local unit = view_model.TargetUnitParamVM
  -- Nothing focused (-1) and commands aren't in the skill table.
  local skill = skill_by_id[property_number.read_integer(view_model.SkillId, "VM_BtlSkillResistPredict.SkillId")]
  if not (skill and unit and unit:IsValid() and unit.BtlUnitParam:IsValid()) then
    return
  end
  local resistances = {}
  for _, status_effect in ipairs(skill.status_effects) do
    resistances[#resistances + 1] = property_number.read_integer(
      unit.BtlUnitParam:GetResistanceToStatusCondition(status_effect),
      ("the resistance to status effect %d"):format(status_effect)
    )
  end
  local is_reflected = skill.is_reflectable and unit.BtlUnitParam:HasStatusCondition(REFLECT_STATUS_EFFECT)
  local resistance =
    resist_prediction.select_resistance(is_reflected, skill.deals_damage, unit.bIsAnalyzed, resistances)
  if not resistance or (view_model.bDisplay and not resist_prediction.replaces_game_indication(resistance)) then
    return
  end
  local data_asset = game_objects.find_resist_prediction_data_asset()
  if not data_asset then
    return
  end
  local predict_property = find_predict_property(data_asset, resistance)
  -- The game's bindings draw what the view model announces and call SetProperty again, which finds the looks shown.
  if view_model.bDisplay then
    if shows_predict_property(view_model, predict_property) then
      return
    end
    view_model.PredictProperty = predict_property
    view_model:K2_BroadcastFieldValueChanged({ FieldName = FName("PredictProperty") })
    return
  end
  view_model.PredictProperty = predict_property
  view_model.bDisplay = true
  view_model:K2_BroadcastFieldValueChanged({ FieldName = FName("PredictProperty") })
  view_model:K2_BroadcastFieldValueChanged({ FieldName = FName("bDisplay") })
end

---@param context UObject
local function on_set_property(context)
  -- UE4SS passes a hook's context wrapped as a RemoteUnrealParam (docs: RegisterHook), unlike its definitions say.
  local appearance = (context --[[@as RemoteUnrealParam<UObject>]]):get()
  -- The appearance widget's outer is the prediction widget's widget tree, whose outer is the prediction widget.
  local widget_tree = appearance:GetOuter()
  if not widget_tree:IsValid() then
    return
  end
  local widget = widget_tree:GetOuter() --[[@as UWBP_BtlSkillResistPredict_C]]
  -- On the next tick, once the game's own call has set the view model.
  ExecuteInGameThread(function()
    show_resist_prediction(widget)
  end)
end

local function register_hook()
  if is_hook_registered then
    return
  end
  local set_property_function = StaticFindObject(SET_PROPERTY_FUNCTION_PATH)
  if not (set_property_function and set_property_function:IsValid()) then
    mod_log.write(SET_PROPERTY_FUNCTION_PATH .. " isn't loaded; the next prediction widget tries again")
    return
  end
  RegisterHook(SET_PROPERTY_FUNCTION_PATH, on_set_property)
  is_hook_registered = true
  mod_log.write("registered the resist indication's hook")
end

---Registers the hook that shows the resist indication, as soon as the first battle has loaded the prediction widget.
function resist_prediction_widgets.register()
  NotifyOnNewObject(VIEW_MODEL_CLASS_PATH, function()
    -- Objects may be created outside the game thread, and the hook is registered once per game session.
    ExecuteInGameThread(register_hook)
  end)
end

---Sets the skills the indication looks up by id.
---@param skills Skill[]? nil when the skill tables aren't loaded, which keeps the last ones.
function resist_prediction_widgets.set_skills(skills)
  if not skills then
    return
  end
  skill_by_id = {}
  for _, skill in ipairs(skills) do
    skill_by_id[skill.id] = skill
  end
end

return resist_prediction_widgets
