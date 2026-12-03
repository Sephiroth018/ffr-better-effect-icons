local skill_icon_tables = require("skill_icon_tables")
local status_bar_tables = require("status_bar_tables")

local function apply_changes()
  -- The skill icons first: they copy the status effect icon rows before the status bar resizes any. On the first apply
  -- no status effect is assigned yet, and no skill has one to skip.
  skill_icon_tables.apply_status_effect_icons(status_bar_tables.get_assigned_status_effects())
  status_bar_tables.show_status_effect_icons()
end

-- The tables are loaded only with the first map, and the game may reload them on a map change.
ExecuteInGameThread(apply_changes)
-- UEngine::LoadMap runs on the game thread, and so does this hook.
RegisterLoadMapPostHook(apply_changes)
