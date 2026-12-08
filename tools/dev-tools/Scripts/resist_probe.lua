-- A development probe: logs how each enemy resists the focused skill's status effects, the focused skill's icon tag,
-- description, status effects, effect rows with their timings and the effect rows their parameters name and
-- reflect-related fields, and each unit's layout, whether it has Reflect and its continuing effects.

local dev_log = require("dev_log")
local game_objects = require("game.game_objects")
local property_number = require("property_number")
local resist_prediction = require("resist_prediction")
local skill_tables = require("game.skill_tables")
local undefined_status_effects = require("undefined_status_effects")

local resist_probe = {}

-- The focused skill's id while no skill is focused.
local NO_SKILL_ID = -1
-- Assumed from the status effect enum's path.
local SKILL_EFFECT_TYPE_ENUM_PATH = "/Script/mucha.eSkillEffectType"

---What the probe reads about effect rows, for one key press.
---@class EffectRowSource
---@field table GameDataTable<FSKILL_EFFECT_DATA>
---@field row_name_by_effect_id table<integer, string>
---@field effect_type_enum UEnum? Absent when it isn't loaded.
---@field status_effect_data_asset UCPP_DA_UI_StatusCondition

---@param widget UWBP_BtlSkillResistPredict_C
---@param skill_by_id table<integer, Skill>
---@return string
local function describe_prediction(widget, skill_by_id)
  -- The widget in WBP_Btl_EnemyUI's class has no view model, and widgets of an earlier battle may linger until they
  -- are collected.
  local view_model = widget.VM_BtlSkillResistPredict
  local unit = view_model and view_model:IsValid() and view_model.TargetUnitParamVM
  if not (unit and unit:IsValid() and unit.BtlUnitParam:IsValid()) then
    return "a prediction widget without an enemy"
  end
  local enemy = ("%s (%s)"):format(unit.ShortName:ToString(), unit.bIsAnalyzed and "analysed" or "not analysed")
  local skill_id = property_number.read_integer(view_model.SkillId, "VM_BtlSkillResistPredict.SkillId")
  if skill_id == NO_SKILL_ID then
    return enemy .. ": no skill focused"
  end
  local skill = skill_by_id[skill_id]
  if not skill then
    return ("%s: skill %d isn't in the skill table"):format(enemy, skill_id)
  end
  local resistances = {}
  for _, status_effect in ipairs(skill.status_effects.on_skill_target) do
    local resistance = property_number.read_integer(
      unit.BtlUnitParam:GetResistanceToStatusCondition(status_effect),
      ("the resistance to status effect %d"):format(status_effect)
    )
    resistances[#resistances + 1] = ("%d: %d"):format(status_effect, resistance)
  end
  return ("%s: skill %d deals %s, resistance by status effect on the skill's target: %s"):format(
    enemy,
    skill_id,
    skill.deals_damage and "damage" or "no damage",
    #resistances > 0 and table.concat(resistances, ", ") or "none"
  )
end

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect integer
---@return string
local function describe_status_effect(data_asset, status_effect)
  return ("%d (icon %s)"):format(status_effect, game_objects.read_status_effect_icon_tag(data_asset, status_effect))
end

---@param row FSKILL_EFFECT_DATA
---@param row_name string The effect row's name, for errors.
---@return integer[]
local function read_parameters(row, row_name)
  local parameters = {}
  row.ParamList:ForEach(function(index, element)
    parameters[#parameters + 1] =
      property_number.read_integer(element:get(), ("%s.ParamList[%d]"):format(row_name, index))
  end)
  return parameters
end

---@return UEnum?
local function find_skill_effect_type_enum()
  local object = StaticFindObject(SKILL_EFFECT_TYPE_ENUM_PATH)
  if object and object:IsValid() then
    -- The path names an enum.
    return object --[[@as UEnum]]
  end
  dev_log.write(SKILL_EFFECT_TYPE_ENUM_PATH .. " isn't loaded: effect types show as numbers only")
  return nil
end

---@param condition FSKILL_CONDITION_DATA
---@param description string Names the condition in errors.
---@return string
local function describe_condition(condition, description)
  return ("condition %d (%d, %d, %d)"):format(
    property_number.read_integer(condition.Condition, description .. ".Condition"),
    property_number.read_integer(condition.param1, description .. ".param1"),
    property_number.read_integer(condition.param2, description .. ".param2"),
    property_number.read_integer(condition.param3, description .. ".param3")
  )
end

---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param effect_type_enum UEnum?
---@param status_effect_data_asset UCPP_DA_UI_StatusCondition
---@return EffectRowSource
local function read_effect_row_source(skill_effect_table, effect_type_enum, status_effect_data_asset)
  ---@type table<integer, string>
  local row_name_by_effect_id = {}
  skill_effect_table:ForEachRow(function(row_name, row)
    row_name_by_effect_id[property_number.read_integer(row.ID, row_name .. ".ID")] = row_name
  end)
  return {
    table = skill_effect_table,
    row_name_by_effect_id = row_name_by_effect_id,
    effect_type_enum = effect_type_enum,
    status_effect_data_asset = status_effect_data_asset,
  }
end

---@param effect_type integer `eSkillEffectType`.
---@param effect_type_enum UEnum?
---@return string
local function describe_effect_type(effect_type, effect_type_enum)
  if not effect_type_enum then
    return tostring(effect_type)
  end
  -- The vendored definitions leave out what GetNameByValue returns, an FName; nil isn't ruled out for a value the enum
  -- lacks.
  local name = effect_type_enum:GetNameByValue(effect_type) --[[@as FName?]]
  return ("%d (%s)"):format(effect_type, name and name:ToString() or "no name")
end

---Logs an effect row's summary after the prefix, and the effect rows its parameters name below it, each further
---indented and each once per key press.
---@param effect_id integer
---@param prefix string
---@param indent string The indent of the summary's line.
---@param source EffectRowSource
---@param logged_effect_ids table<integer, true>
local function log_effect_row(effect_id, prefix, indent, source, logged_effect_ids)
  local row_name = source.row_name_by_effect_id[effect_id]
  if not row_name then
    dev_log.write(indent .. prefix .. "no row in the effect table")
    return
  end
  if logged_effect_ids[effect_id] ~= nil then
    dev_log.write(indent .. prefix .. "logged above")
    return
  end
  logged_effect_ids[effect_id] = true
  local row = source.table:FindRow(row_name) or error(("effect row %s isn't in the effect table"):format(row_name))
  local parameters = read_parameters(row, row_name)
  dev_log.write(
    (
      "%s%seffect type %s, status effect %s, parameters [%s], apply timing %d, proceed timing %d, "
      .. "end action count %d, unremovable %s, add probability %d, activation probability %d, activation %s"
    ):format(
      indent,
      prefix,
      describe_effect_type(
        property_number.read_integer(row.EffectType, row_name .. ".EffectType"),
        source.effect_type_enum
      ),
      describe_status_effect(
        source.status_effect_data_asset,
        property_number.read_integer(row.statusCondition, row_name .. ".statusCondition")
      ),
      table.concat(parameters, ", "),
      property_number.read_integer(row.applyTiming, row_name .. ".applyTiming"),
      property_number.read_integer(row.proceedTiming, row_name .. ".proceedTiming"),
      property_number.read_integer(row.effectEndActionNum, row_name .. ".effectEndActionNum"),
      tostring(row.isUnremovable),
      property_number.read_integer(row.addProbability, row_name .. ".addProbability"),
      property_number.read_integer(row.activationProbability, row_name .. ".activationProbability"),
      describe_condition(row.activationCondition, row_name .. ".activationCondition")
    )
  )
  for index, parameter in ipairs(parameters) do
    if source.row_name_by_effect_id[parameter] ~= nil then
      -- A small parameter may be a count or a number of turns that equals an effect id by coincidence.
      log_effect_row(
        parameter,
        ("parameter %d matches effect id %d: "):format(index, parameter),
        indent .. "  ",
        source,
        logged_effect_ids
      )
    end
  end
end

---Describes each bundle entry's timings and condition, in slot order.
---@param row FSKILL_DATA
---@param row_name string The skill row's name, for errors.
---@return string[]
local function describe_bundle_timings(row, row_name)
  local descriptions = {}
  row.effectBundleList:ForEach(function(index, element)
    local bundle = element:get() --[[@as FSKILL_EFFECT_BUNDLE]]
    local bundle_name = ("%s.effectBundleList[%d]"):format(row_name, index)
    descriptions[#descriptions + 1] = ("active skill timing %d, passive skill timing %d, %s"):format(
      property_number.read_integer(bundle.activeSkillAddTiming, bundle_name .. ".activeSkillAddTiming"),
      property_number.read_integer(bundle.passiveSkillAddTiming, bundle_name .. ".passiveSkillAddTiming"),
      describe_condition(bundle.conditionData, bundle_name .. ".conditionData")
    )
  end)
  return descriptions
end

---Logs one line per used bundle entry, with its effect row and the effect rows its parameters name.
---@param skill Skill
---@param row FSKILL_DATA
---@param source EffectRowSource
local function log_bundle_entries(skill, row, source)
  ---@type table<integer, true>
  local logged_effect_ids = {}
  local timings = describe_bundle_timings(row, skill.row_name)
  -- Both lists hold one element per slot, unused ones included, so a slot indexes both.
  for slot, entry in ipairs(skill_tables.read_bundle_entries(row, skill.row_name)) do
    -- An unused slot's effect id is -1.
    if entry.effect_id ~= -1 then
      log_effect_row(
        entry.effect_id,
        ("effect %d: target type %d, target relation %d, %s, "):format(
          entry.effect_id,
          entry.target_type,
          entry.target_relation,
          timings[slot]
        ),
        "  ",
        source,
        logged_effect_ids
      )
    end
  end
end

---@param skill_id integer
---@param skill_by_id table<integer, Skill>
---@param skill_table GameDataTable<FSKILL_DATA>
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param data_asset UCPP_DA_UI_StatusCondition
local function log_skill(skill_id, skill_by_id, skill_table, skill_effect_table, data_asset)
  if skill_id == NO_SKILL_ID then
    dev_log.write("no skill focused")
    return
  end
  local skill = skill_by_id[skill_id]
  if not skill then
    dev_log.write(("focused skill %d isn't in the skill table"):format(skill_id))
    return
  end
  local row = skill_tables.find_row(skill_table, skill)
  local effect_type_enum = find_skill_effect_type_enum()
  dev_log.write(
    (
      "focused skill %d: icon %s, status effect %s, attribute %d, reflect penetration %s, target type %d, deals %s, "
      .. "skill effect type %s, description: %s"
    ):format(
      skill_id,
      row.SkillIcon.TagName:ToString(),
      describe_status_effect(
        data_asset,
        property_number.read_integer(row.statusCondition, "FSKILL_DATA.statusCondition")
      ),
      property_number.read_integer(row.skillAttrType, "FSKILL_DATA.skillAttrType"),
      tostring(row.isReflectPenetration),
      property_number.read_integer(row.TargetType, "FSKILL_DATA.TargetType"),
      skill.deals_damage and "damage" or "no damage",
      describe_effect_type(
        property_number.read_integer(row.skillEffectType, "FSKILL_DATA.skillEffectType"),
        effect_type_enum
      ),
      -- Kept on the log line.
      (row.Description:ToString():gsub("\r?\n", " / "))
    )
  )
  log_bundle_entries(skill, row, read_effect_row_source(skill_effect_table, effect_type_enum, data_asset))
end

---@generic T : UObject
---@param objects TArray<T>
---@return T[]
local function list_objects(objects)
  local list = {}
  objects:ForEach(function(_, element)
    -- The arrays the probe reads hold objects.
    list[#list + 1] = element:get() --[[@as UObject]]
  end)
  return list
end

---@param object UObject A valid object.
---@return string
local function read_class_name(object)
  return object:GetClass():GetFName():ToString()
end

---@param objects UObject[]
---@return string
local function describe_class_names(objects)
  local class_names = {}
  for _, object in ipairs(objects) do
    class_names[#class_names + 1] = object:IsValid() and read_class_name(object) or "an invalid object"
  end
  return #class_names > 0 and table.concat(class_names, ", ") or "none"
end

---@param canvas UCanvasPanel
---@return UObject[] # An empty slot, or a slot without a child, is listed as the invalid object it reads as.
local function list_children(canvas)
  local children = {}
  canvas.Slots:ForEach(function(_, element)
    local slot = element:get() --[[@as UPanelSlot]]
    children[#children + 1] = slot:IsValid() and slot.Content or slot
  end)
  return children
end

---Logs the unit's layout, then one line per continuing effect.
---@param layout UWBP_Btl_UnitUILayout_C
local function log_unit_layout(layout)
  local unit = layout.CPP_VM_BtlUnitParam
  if not (unit and unit:IsValid() and unit.BtlUnitParam:IsValid()) then
    dev_log.write("a unit layout without a unit")
    return
  end
  local unit_parameter = unit.BtlUnitParam
  local continuing_effects = list_objects(unit_parameter.m_ContEffectList)
  dev_log.write(
    (
      "%s: relation %d, Reflect %s, target select state %d, layout entries: %s, canvas children: %s, "
      .. "%d continuing effects"
    ):format(
      unit.ShortName:ToString(),
      property_number.read_integer(unit:GetRelation(), "VM_BtlUnitParam.GetRelation"),
      tostring(unit_parameter:HasStatusCondition(resist_prediction.REFLECT_STATUS_EFFECT)),
      property_number.read_integer(unit.TargetSelectState, "VM_BtlUnitParam.TargetSelectState"),
      describe_class_names(list_objects(layout.EntryLayoutWidgetList)),
      describe_class_names(list_children(layout.Canvas_Layout)),
      #continuing_effects
    )
  )
  for _, effect in ipairs(continuing_effects) do
    if effect:IsValid() then
      dev_log.write(
        ("  continuing effect %s: effect %d, status effect %d, %d turns left"):format(
          read_class_name(effect),
          property_number.read_integer(effect:GetEffectData().ID, "UCPP_ContEffect.GetEffectData.ID"),
          property_number.read_integer(effect:GetStatusCondition(), "UCPP_ContEffect.GetStatusCondition"),
          property_number.read_integer(effect:GetLifeTurn(), "UCPP_ContEffect.GetLifeTurn")
        )
      )
    else
      dev_log.write("  an invalid continuing effect")
    end
  end
end

---@param layouts UWBP_Btl_UnitUILayout_C[]
---@return UCPP_VM_Battle? # The battle's view model of the first layout that has a valid one.
local function find_battle(layouts)
  for _, layout in ipairs(layouts) do
    local battle = layout.CPP_VM_Battle
    if battle and battle:IsValid() then
      return battle
    end
  end
  return nil
end

---@param layouts UWBP_Btl_UnitUILayout_C[]
---@param skill_by_id table<integer, Skill>
---@param skill_table GameDataTable<FSKILL_DATA>
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param data_asset UCPP_DA_UI_StatusCondition
local function log_focused_skill(layouts, skill_by_id, skill_table, skill_effect_table, data_asset)
  local battle = find_battle(layouts)
  if not battle then
    dev_log.write("no unit layout with a battle view model")
    return
  end
  log_skill(
    property_number.read_integer(battle.FocusSkillId, "VM_Battle.FocusSkillId"),
    skill_by_id,
    skill_table,
    skill_effect_table,
    data_asset
  )
end

---Logs the battle's enemies, focused skill and unit layouts; it calls the game's functions, so it runs on the game
---thread.
function resist_probe.log_battle()
  local widgets = game_objects.find_prediction_widgets()
  if not widgets then
    dev_log.write("no prediction widgets: not in battle")
    return
  end
  local skill_table = game_objects.find_skill_table()
  local skill_effect_table = game_objects.find_skill_effect_table()
  local status_effect_enum = game_objects.find_status_effect_enum()
  local status_effect_data_asset = game_objects.find_status_effect_data_asset()
  if not (skill_table and skill_effect_table and status_effect_enum and status_effect_data_asset) then
    return
  end
  ---@type table<integer, Skill>
  local skill_by_id = {}
  -- The mod leaves the status effects it assigns out of a skill's status effects; they are among the undefined ones.
  local skills =
    skill_tables.list(skill_table, skill_effect_table, undefined_status_effects.collect(status_effect_enum))
  for _, skill in ipairs(skills) do
    skill_by_id[skill.id] = skill
  end
  for _, widget in ipairs(widgets) do
    dev_log.write(describe_prediction(widget, skill_by_id))
  end
  local layouts = game_objects.find_unit_layouts()
  if not layouts then
    dev_log.write("no unit layouts")
    return
  end
  log_focused_skill(layouts, skill_by_id, skill_table, skill_effect_table, status_effect_data_asset)
  for _, layout in ipairs(layouts) do
    log_unit_layout(layout)
  end
end

return resist_probe
