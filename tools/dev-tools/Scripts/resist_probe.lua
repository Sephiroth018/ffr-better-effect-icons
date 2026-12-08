-- A development probe: logs how each enemy resists the focused skill's status effects, the focused skill's icon tag,
-- status effects, effect rows and reflect-related fields, and each unit's layout and whether it has Reflect.

local dev_log = require("dev_log")
local game_objects = require("game.game_objects")
local property_number = require("property_number")
local resist_prediction = require("resist_prediction")
local skill_tables = require("game.skill_tables")
local undefined_status_effects = require("undefined_status_effects")

local resist_probe = {}

-- The focused skill's id while no skill is focused.
local NO_SKILL_ID = -1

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

---@param parameters TArray<integer>
---@return string
local function describe_parameters(parameters)
  local values = {}
  parameters:ForEach(function(_, element)
    values[#values + 1] = tostring(element:get())
  end)
  return "[" .. table.concat(values, ", ") .. "]"
end

---Describes the effect rows with the given ids, in one pass over the effect table.
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param effect_ids table<integer, true>
---@param data_asset UCPP_DA_UI_StatusCondition
---@return table<integer, string>
local function describe_effect_rows(skill_effect_table, effect_ids, data_asset)
  local description_by_effect_id = {}
  skill_effect_table:ForEachRow(function(row_name, row)
    local effect_id = property_number.read_integer(row.ID, row_name .. ".ID")
    if effect_ids[effect_id] ~= nil then
      description_by_effect_id[effect_id] = ("effect type %d, status effect %s, parameters %s"):format(
        property_number.read_integer(row.EffectType, row_name .. ".EffectType"),
        describe_status_effect(
          data_asset,
          property_number.read_integer(row.statusCondition, row_name .. ".statusCondition")
        ),
        describe_parameters(row.ParamList)
      )
    end
  end)
  return description_by_effect_id
end

---@param skill Skill
---@param row FSKILL_DATA
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param data_asset UCPP_DA_UI_StatusCondition
---@return string[] # One line per used bundle entry.
local function describe_bundle_entries(skill, row, skill_effect_table, data_asset)
  ---@type SkillEffectBundleEntry[]
  local entries = {}
  ---@type table<integer, true>
  local effect_ids = {}
  for _, entry in ipairs(skill_tables.read_bundle_entries(row, skill.row_name)) do
    -- An unused slot's effect id is -1.
    if entry.effect_id ~= -1 then
      entries[#entries + 1] = entry
      effect_ids[entry.effect_id] = true
    end
  end
  local description_by_effect_id = describe_effect_rows(skill_effect_table, effect_ids, data_asset)
  local lines = {}
  for _, entry in ipairs(entries) do
    lines[#lines + 1] = ("  effect %d: target type %d, target relation %d, %s"):format(
      entry.effect_id,
      entry.target_type,
      entry.target_relation,
      description_by_effect_id[entry.effect_id] or "no row in the effect table"
    )
  end
  return lines
end

---@param skill_id integer
---@param skill_by_id table<integer, Skill>
---@param skill_table GameDataTable<FSKILL_DATA>
---@param skill_effect_table GameDataTable<FSKILL_EFFECT_DATA>
---@param data_asset UCPP_DA_UI_StatusCondition
---@return string[]
local function describe_focused_skill(skill_id, skill_by_id, skill_table, skill_effect_table, data_asset)
  if skill_id == NO_SKILL_ID then
    return { "no skill focused" }
  end
  local skill = skill_by_id[skill_id]
  if not skill then
    return { ("focused skill %d isn't in the skill table"):format(skill_id) }
  end
  local row = skill_tables.find_row(skill_table, skill)
  local lines = {
    ("focused skill %d: icon %s, status effect %s, attribute %d, reflect penetration %s, target type %d, deals %s"):format(
      skill_id,
      row.SkillIcon.TagName:ToString(),
      describe_status_effect(
        data_asset,
        property_number.read_integer(row.statusCondition, "FSKILL_DATA.statusCondition")
      ),
      property_number.read_integer(row.skillAttrType, "FSKILL_DATA.skillAttrType"),
      tostring(row.isReflectPenetration),
      property_number.read_integer(row.TargetType, "FSKILL_DATA.TargetType"),
      skill.deals_damage and "damage" or "no damage"
    ),
  }
  for _, line in ipairs(describe_bundle_entries(skill, row, skill_effect_table, data_asset)) do
    lines[#lines + 1] = line
  end
  return lines
end

---@param objects TArray<UObject>
---@return UObject[]
local function list_objects(objects)
  local list = {}
  objects:ForEach(function(_, element)
    -- The arrays the probe reads hold objects.
    list[#list + 1] = element:get() --[[@as UObject]]
  end)
  return list
end

---@param objects UObject[]
---@return string
local function describe_class_names(objects)
  local class_names = {}
  for _, object in ipairs(objects) do
    class_names[#class_names + 1] = object:IsValid() and object:GetClass():GetFName():ToString() or "an invalid object"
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

---@param layout UWBP_Btl_UnitUILayout_C
---@return string
local function describe_unit_layout(layout)
  local unit = layout.CPP_VM_BtlUnitParam
  if not (unit and unit:IsValid() and unit.BtlUnitParam:IsValid()) then
    return "a unit layout without a unit"
  end
  local unit_parameter = unit.BtlUnitParam
  return (
    "%s: relation %d, Reflect %s, target select state %d, layout entries: %s, canvas children: %s, "
    .. "continuing effects: %s"
  ):format(
    unit.ShortName:ToString(),
    property_number.read_integer(unit:GetRelation(), "VM_BtlUnitParam.GetRelation"),
    tostring(unit_parameter:HasStatusCondition(resist_prediction.REFLECT_STATUS_EFFECT)),
    property_number.read_integer(unit.TargetSelectState, "VM_BtlUnitParam.TargetSelectState"),
    describe_class_names(list_objects(layout.EntryLayoutWidgetList)),
    describe_class_names(list_children(layout.Canvas_Layout)),
    describe_class_names(list_objects(unit_parameter.m_ContEffectList))
  )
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
  local lines = describe_focused_skill(
    property_number.read_integer(battle.FocusSkillId, "VM_Battle.FocusSkillId"),
    skill_by_id,
    skill_table,
    skill_effect_table,
    data_asset
  )
  for _, line in ipairs(lines) do
    dev_log.write(line)
  end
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
    dev_log.write(describe_unit_layout(layout))
  end
end

return resist_probe
