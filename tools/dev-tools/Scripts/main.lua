-- The development tools: a second UE4SS mod that reads the mod's modules. Ctrl+F5 runs the tooltip probe, then in
-- battle the resist probe, Ctrl+F6 the self-check, Ctrl+F7 lists the skills with a status effect icon and then runs
-- the skill effect and skill source censuses.

-- The source of this file is its path, as UE4SS loaded it from the development tools' folder in Mods.
local script_info = debug.getinfo(1, "S")
local mods_folder = script_info and script_info.source:match("^@(.*[/\\])[^/\\]+[/\\]Scripts[/\\]main%.lua$")
if not mods_folder then
  error("the development tools aren't loaded from <Mods>/<development tools>/Scripts/main.lua")
end
-- UE4SS puts only the development tools' own Scripts folder on the module path; the mod lies next to them in Mods.
-- The tools' modules require the mod's, so this comes before them.
local mod_scripts_folder = mods_folder .. "BetterEffectIcons/Scripts/"
package.path = mod_scripts_folder .. "?.lua;" .. package.path

local dev_log = require("dev_log")
local resist_probe = require("resist_probe")
local self_check = require("self_check")
local skill_effect_census = require("skill_effect_census")
local skill_icon_census = require("skill_icon_census")
local skill_source_census = require("skill_source_census")
local tooltip_probe = require("tooltip_probe")

dev_log.write("reads the mod's modules from " .. mod_scripts_folder)
RegisterKeyBind(Key.F5, { ModifierKey.CONTROL }, function()
  -- Key binds run outside the game thread, and the probes call the game's functions. Two calls, so that an error in
  -- one probe leaves the other running.
  ExecuteInGameThread(tooltip_probe.log_tooltips)
  ExecuteInGameThread(resist_probe.log_battle)
end)
RegisterKeyBind(Key.F6, { ModifierKey.CONTROL }, function()
  ExecuteInGameThread(self_check.run)
end)
RegisterKeyBind(Key.F7, { ModifierKey.CONTROL }, function()
  ExecuteInGameThread(function()
    skill_icon_census.run()
    skill_effect_census.run()
    skill_source_census.run()
  end)
end)
