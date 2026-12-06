local game_objects = require("game.game_objects")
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
-- The class names of the prediction widget's appearance widget, which the mod also creates over party members, and
-- the break logo over a unit, whose place the mod's widget takes.
local APPEARANCE_CLASS_NAME = "WBP_BtlSkillResistPredictAppearance_C"
local BREAK_LOGO_CLASS_NAME = "WBP_Btl_Logo_Break_C"
-- ESlateVisibility's values: HitTestInvisible leaves clicks to the unit below.
local COLLAPSED = 1
local HIT_TEST_INVISIBLE = 3

-- Whether the hook on SetProperty is registered; RegisterHook would add a second hook on a second call.
local is_hook_registered = false
-- The skills by id, from the last apply: reading the skill table on every focus change would be too slow.
---@type table<integer, Skill>
local skill_by_id = {}
-- Whether the pass over the party's layouts is scheduled: every enemy's SetProperty would schedule one of its own.
local is_party_update_scheduled = false
-- Whether a layout without a break logo was logged: the hook would log it on every focus change.
local is_missing_break_logo_logged = false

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

---@param skill_id any A focused skill's id, read from a game property.
---@param skill_id_description string Names the property in the integer check's error.
---@return Skill? # nil while nothing is focused (-1) and for commands, which aren't in the skill table.
local function find_skill(skill_id, skill_id_description)
  return skill_by_id[property_number.read_integer(skill_id, skill_id_description)]
end

---@param unit_parameter UCPP_BtlUnitParameter
---@param status_effects integer[]
---@return integer[] # The unit's resistance to each status effect.
local function read_resistances(unit_parameter, status_effects)
  local resistances = {}
  for _, status_effect in ipairs(status_effects) do
    resistances[#resistances + 1] = property_number.read_integer(
      unit_parameter:GetResistanceToStatusCondition(status_effect),
      ("the resistance to status effect %d"):format(status_effect)
    )
  end
  return resistances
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
  local skill = find_skill(view_model.SkillId, "VM_BtlSkillResistPredict.SkillId")
  if not (skill and unit and unit:IsValid() and unit.BtlUnitParam:IsValid()) then
    return
  end
  local is_reflected = skill.is_reflectable
    and unit.BtlUnitParam:HasStatusCondition(resist_prediction.REFLECT_STATUS_EFFECT)
  local resistance = resist_prediction.select_resistance(
    is_reflected,
    view_model.bDisplay,
    skill.deals_damage,
    unit.bIsAnalyzed,
    function()
      -- The caster's side's status effects can't land on the enemy.
      return read_resistances(unit.BtlUnitParam, skill.status_effects.on_skill_target)
    end
  )
  if not resistance then
    return
  end
  local data_asset = game_objects.find_resist_prediction_data_asset()
  if not data_asset then
    return
  end
  local predict_property = find_predict_property(data_asset, resistance)
  -- Hidden, the looks it holds don't count.
  local sets_looks, sets_display = resist_prediction.plan_draw(
    view_model.bDisplay,
    view_model.bDisplay and shows_predict_property(view_model, predict_property)
  )
  if sets_looks then
    view_model.PredictProperty = predict_property
    view_model:K2_BroadcastFieldValueChanged({ FieldName = FName("PredictProperty") })
  end
  if sets_display then
    view_model.bDisplay = true
    view_model:K2_BroadcastFieldValueChanged({ FieldName = FName("bDisplay") })
  end
end

---@param object UObject
---@return string
local function get_class_name(object)
  return object:GetClass():GetFName():ToString()
end

---@param canvas UCanvasPanel
---@param child_class_name string
---@return UCanvasPanelSlot? # The slot of the canvas's first child of the class.
local function find_slot(canvas, child_class_name)
  ---@type UCanvasPanelSlot?
  local found_slot = nil
  canvas.Slots:ForEach(function(_, element)
    -- A canvas's slots are canvas slots.
    local slot = element:get() --[[@as UCanvasPanelSlot]]
    if slot:IsValid() and slot.Content:IsValid() and get_class_name(slot.Content) == child_class_name then
      found_slot = slot
      return true
    end
  end)
  return found_slot
end

---Creates the widget that shows a party member's Reflect, in the break logo's place of its layout's canvas.
---@param layout UWBP_Btl_UnitUILayout_C
---@return UWBP_BtlSkillResistPredictAppearance_C? # nil when the canvas has no break logo or a game object isn't loaded.
local function create_reflect_appearance(layout)
  local canvas = layout.Canvas_Layout
  local break_logo_slot = find_slot(canvas, BREAK_LOGO_CLASS_NAME)
  if not break_logo_slot then
    if not is_missing_break_logo_logged then
      mod_log.write("a party member's layout has no break logo to place Reflect at")
      is_missing_break_logo_logged = true
    end
    return nil
  end
  local widget_blueprint_library = game_objects.find_widget_blueprint_library()
  local appearance_class = game_objects.find_resist_prediction_appearance_class()
  local data_asset = game_objects.find_resist_prediction_data_asset()
  if not (widget_blueprint_library and appearance_class and data_asset) then
    return nil
  end
  -- Create returns a widget of the class it's given.
  local appearance = widget_blueprint_library:Create(layout, appearance_class, nil) --[[@as UWBP_BtlSkillResistPredictAppearance_C]]
  if not appearance:IsValid() then
    error("couldn't create the widget for a party member's Reflect")
  end
  local slot = canvas:AddChildToCanvas(appearance)
  slot:SetLayout(break_logo_slot.LayoutData)
  slot:SetAutoSize(break_logo_slot.bAutoSize)
  slot:SetZOrder(break_logo_slot.ZOrder)
  -- Once it's in the canvas, so that nothing the widget does on construction overwrites the looks.
  appearance:SetProperty(find_predict_property(data_asset, resist_prediction.REFLECT))
  return appearance
end

---Shows the party member's Reflect of the focused skill, or hides it.
---@param layout UWBP_Btl_UnitUILayout_C
local function update_party_member(layout)
  if not layout:IsValid() then
    return
  end
  -- Layouts of an earlier battle linger without a unit until they are collected.
  local unit = layout.CPP_VM_BtlUnitParam
  if not (unit and unit:IsValid() and unit.BtlUnitParam:IsValid() and layout.Canvas_Layout:IsValid()) then
    return
  end
  local battle = layout.CPP_VM_Battle
  local is_skill_reflectable = false
  if battle and battle:IsValid() then
    local skill = find_skill(battle.FocusSkillId, "VM_Battle.FocusSkillId")
    is_skill_reflectable = skill ~= nil and skill.is_reflectable
  end
  local shows_reflect = resist_prediction.shows_party_member_reflect(
    property_number.read_integer(unit:GetRelation(), "VM_BtlUnitParam.GetRelation"),
    unit.BtlUnitParam:HasStatusCondition(resist_prediction.REFLECT_STATUS_EFFECT),
    is_skill_reflectable
  )
  -- The mod's widget is the only appearance widget directly in a unit's canvas: an enemy's is nested in its EnemyUI.
  local appearance_slot = find_slot(layout.Canvas_Layout, APPEARANCE_CLASS_NAME)
  local appearance = appearance_slot and appearance_slot.Content --[[@as UWBP_BtlSkillResistPredictAppearance_C?]]
  if not shows_reflect then
    if appearance then
      appearance:SetVisibility(COLLAPSED)
    end
    return
  end
  appearance = appearance or create_reflect_appearance(layout)
  if appearance then
    appearance:SetVisibility(HIT_TEST_INVISIBLE)
  end
end

local function update_party_members()
  local layouts = game_objects.find_unit_layouts()
  if not layouts then
    return
  end
  for _, layout in ipairs(layouts) do
    update_party_member(layout)
  end
end

---@param context UObject
local function on_set_property(context)
  -- UE4SS passes a hook's context wrapped as a RemoteUnrealParam (docs: RegisterHook), unlike its definitions say.
  local appearance = (context --[[@as RemoteUnrealParam<UObject>]]):get()
  -- The appearance widget's outer is the prediction widget's widget tree, whose outer is the prediction widget. The
  -- mod's own widgets over party members aren't in a prediction widget and are skipped.
  local widget_tree = appearance:GetOuter()
  if not widget_tree:IsValid() then
    return
  end
  local widget = widget_tree:GetOuter()
  if not (widget:IsValid() and get_class_name(widget) == game_objects.PREDICTION_WIDGET_CLASS_NAME) then
    return
  end
  -- On the next tick, once the game's own call has set the view model.
  ExecuteInGameThread(function()
    show_resist_prediction(widget --[[@as UWBP_BtlSkillResistPredict_C]])
  end)
  if is_party_update_scheduled then
    return
  end
  is_party_update_scheduled = true
  ExecuteInGameThread(function()
    -- Before the update, so that an error in it doesn't leave the flag set.
    is_party_update_scheduled = false
    update_party_members()
  end)
end

---@param logs_unloaded_function boolean Whether to log that the hooked function isn't loaded yet.
local function register_hook(logs_unloaded_function)
  if is_hook_registered then
    return
  end
  local set_property_function = StaticFindObject(SET_PROPERTY_FUNCTION_PATH)
  if not (set_property_function and set_property_function:IsValid()) then
    if logs_unloaded_function then
      mod_log.write(SET_PROPERTY_FUNCTION_PATH .. " isn't loaded; the next prediction widget tries again")
    end
    return
  end
  RegisterHook(SET_PROPERTY_FUNCTION_PATH, on_set_property)
  is_hook_registered = true
  mod_log.write("registered the resist indication's hook")
end

---Registers the hook that shows the resist indication: at once when a battle has loaded the prediction widget, as
---after a hot reload in a battle, which creates no new view model; else as soon as the first battle loads it.
function resist_prediction_widgets.register()
  -- Silent: at a game start the function isn't loaded yet.
  ExecuteInGameThread(function()
    register_hook(false)
  end)
  NotifyOnNewObject(VIEW_MODEL_CLASS_PATH, function()
    -- Objects may be created outside the game thread, and the hook is registered once per Lua state.
    ExecuteInGameThread(function()
      register_hook(true)
    end)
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
