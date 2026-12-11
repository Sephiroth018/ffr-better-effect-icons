-- The development tools: a second UE4SS mod that reads the mod's modules. Ctrl+F5 shows a panel whose rows run the
-- tooltip probe, then in battle the resist probe; the self-check; and the list of the skills with a status effect
-- icon, then the skill effect and skill source censuses.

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
local dev_panel = require("dev_panel")
local resist_probe = require("resist_probe")
local self_check = require("self_check")
local skill_effect_census = require("skill_effect_census")
local skill_icon_census = require("skill_icon_census")
local skill_source_census = require("skill_source_census")
local tooltip_probe = require("tooltip_probe")

dev_log.write("reads the mod's modules from " .. mod_scripts_folder)
dev_panel.register({
  {
    label = "Tooltip and battle probe",
    run = function()
      -- Two calls, so that an error in one probe leaves the other running.
      ExecuteInGameThread(tooltip_probe.log_tooltips)
      ExecuteInGameThread(resist_probe.log_battle)
    end,
  },
  { label = "Self-check", run = self_check.run },
  {
    label = "Censuses",
    run = function()
      skill_icon_census.run()
      skill_effect_census.run()
      skill_source_census.run()
    end,
  },
})
