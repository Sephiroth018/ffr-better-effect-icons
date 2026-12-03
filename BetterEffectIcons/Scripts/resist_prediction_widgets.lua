local mod_log = require("mod_log")

local resist_prediction_widgets = {}

-- The game calls it on every change of the focused skill.
local SET_PROPERTY_FUNCTION_PATH =
  "/Game/UI/Battle/Skill/Resist/Predict/Widget/WBP_BtlSkillResistPredictAppearance.WBP_BtlSkillResistPredictAppearance_C:SetProperty"
-- Created with every prediction widget, which loads only with a battle.
local VIEW_MODEL_CLASS_PATH = "/Script/mucha.CPP_VM_BtlSkillResistPredict"

-- Whether the hook on SetProperty is registered; RegisterHook would add a second hook on a second call.
local is_hook_registered = false

---@param context UObject
local function on_set_property(context)
  -- UE4SS passes a hook's context wrapped as a RemoteUnrealParam (docs: RegisterHook), unlike its definitions say.
  local appearance = (context --[[@as RemoteUnrealParam<UObject>]]):get()
  -- The appearance widget's outer is the prediction widget's widget tree, whose outer is the prediction widget.
  local widget = appearance:GetOuter():GetOuter() --[[@as UWBP_BtlSkillResistPredict_C]]
  mod_log.write(("SetProperty: skill %d"):format(widget.VM_BtlSkillResistPredict.SkillId))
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

return resist_prediction_widgets
