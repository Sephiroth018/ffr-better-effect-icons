local mod_log = require("mod_log")
local mod_version = require("mod_version")
local resist_prediction_widgets = require("game.resist_prediction_widgets")
local skill_icon_tables = require("game.skill_icon_tables")
local skill_tables = require("game.skill_tables")
local status_bar_tables = require("game.status_bar_tables")

local function apply_changes()
  -- The status bar first: it assigns the status effects the skill icons and the resist indication skip.
  status_bar_tables.show_status_effect_icons()
  local skills = skill_tables.list_from_loaded_tables(status_bar_tables.get_assigned_status_effects())
  skill_icon_tables.apply_status_effect_icons(skills)
  resist_prediction_widgets.set_skills(skills)
end

mod_log.write("version " .. mod_version.current)

-- The tables are loaded only with the first map, and the game may reload them on a map change.
ExecuteInGameThread(apply_changes)
-- UEngine::LoadMap runs on the game thread, and so does this hook.
RegisterLoadMapPostHook(apply_changes)
resist_prediction_widgets.register()
