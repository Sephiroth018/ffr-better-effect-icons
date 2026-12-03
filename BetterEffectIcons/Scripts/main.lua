local resist_prediction_widgets = require("resist_prediction_widgets")
local skill_icon_tables = require("skill_icon_tables")
local status_bar_tables = require("status_bar_tables")

local function apply_changes()
  -- The status bar first: it assigns the status effects the skill icons and the resist indication skip.
  status_bar_tables.show_status_effect_icons()
  local assigned_status_effects = status_bar_tables.get_assigned_status_effects()
  skill_icon_tables.apply_status_effect_icons(assigned_status_effects)
  resist_prediction_widgets.read_skills(assigned_status_effects)
end

-- The tables are loaded only with the first map, and the game may reload them on a map change.
ExecuteInGameThread(apply_changes)
-- UEngine::LoadMap runs on the game thread, and so does this hook.
RegisterLoadMapPostHook(apply_changes)
resist_prediction_widgets.register()
