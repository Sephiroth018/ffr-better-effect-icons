-- A development probe: on Ctrl+F5 in battle, logs how each enemy resists the focused skill's status effects.

-- The source of this file is its path, as UE4SS loaded it from the probe's folder in Mods.
local script_info = debug.getinfo(1, "S")
local mods_folder = script_info and script_info.source:match("^@(.*[/\\])[^/\\]+[/\\]Scripts[/\\]main%.lua$")
if not mods_folder then
  error("the probe isn't loaded from <Mods>/<probe>/Scripts/main.lua")
end
-- UE4SS puts only the probe's own Scripts folder on the module path; the mod lies next to the probe in Mods.
local mod_scripts_folder = mods_folder .. "BetterEffectIcons/Scripts/"
package.path = mod_scripts_folder .. "?.lua;" .. package.path

local game_objects = require("game_objects")
local property_number = require("property_number")
local skill_status_effect_tables = require("skill_status_effect_tables")

-- The focused skill's id while no skill is focused.
local NO_SKILL_ID = -1
-- eUnitStatusCondition's values fit in a byte.
local MAX_STATUS_EFFECT = 255

---@param message string
local function write_log(message)
  print("[BetterEffectIconsResistProbe] " .. message .. "\n")
end

---Collects the status effects the enum doesn't define. They include those the mod assigns to its status bar icons,
---which it leaves out of a skill's status effects, but which the probe can't read from the mod's Lua state.
---@param status_effect_enum UEnum
---@return table<integer, true>
local function collect_undefined_status_effects(status_effect_enum)
  ---@type table<integer, true>
  local defined_status_effects = {}
  ---@param _ FName
  ---@param value integer
  status_effect_enum:ForEachName(function(_, value)
    defined_status_effects[value] = true
  end)
  ---@type table<integer, true>
  local undefined_status_effects = {}
  for status_effect = 0, MAX_STATUS_EFFECT do
    if not defined_status_effects[status_effect] then
      undefined_status_effects[status_effect] = true
    end
  end
  return undefined_status_effects
end

---@param widget UWBP_BtlSkillResistPredict_C
---@param skill_by_id table<integer, SkillStatusEffects>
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
  for _, status_effect in ipairs(skill.status_effects) do
    local resistance = property_number.read_integer(
      unit.BtlUnitParam:GetResistanceToStatusCondition(status_effect),
      ("the resistance to status effect %d"):format(status_effect)
    )
    resistances[#resistances + 1] = ("%d: %d"):format(status_effect, resistance)
  end
  return ("%s: skill %d deals %s, resistance by status effect: %s"):format(
    enemy,
    skill_id,
    skill.deals_damage and "damage" or "no damage",
    #resistances > 0 and table.concat(resistances, ", ") or "none"
  )
end

local function log_resist_predictions()
  local widgets = FindAllOf("WBP_BtlSkillResistPredict_C")
  if not widgets then
    write_log("no prediction widgets: not in battle")
    return
  end
  local skill_table = game_objects.find_skill_table()
  local skill_effect_table = game_objects.find_skill_effect_table()
  local status_effect_enum = game_objects.find_status_effect_enum()
  if not (skill_table and skill_effect_table and status_effect_enum) then
    return
  end
  ---@type table<integer, SkillStatusEffects>
  local skill_by_id = {}
  local skills = skill_status_effect_tables.list(
    skill_table,
    skill_effect_table,
    collect_undefined_status_effects(status_effect_enum)
  )
  for _, skill in ipairs(skills) do
    skill_by_id[skill.id] = skill
  end
  for _, widget in ipairs(widgets) do
    -- FindAllOf returns instances of the class it names.
    write_log(describe_prediction(widget --[[@as UWBP_BtlSkillResistPredict_C]], skill_by_id))
  end
end

write_log("reads the mod's modules from " .. mod_scripts_folder)
RegisterKeyBind(Key.F5, { ModifierKey.CONTROL }, function()
  -- Key binds run outside the game thread, and the probe calls the game's functions.
  ExecuteInGameThread(log_resist_predictions)
end)
