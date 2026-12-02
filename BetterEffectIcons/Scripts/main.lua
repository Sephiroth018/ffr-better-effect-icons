local skill_icon_tables = require("skill_icon_tables")

-- The tables may be loaded only with the first map, and the game reloads them on some map changes.
ExecuteInGameThread(skill_icon_tables.apply_status_effect_icons)
-- UEngine::LoadMap runs on the game thread, and so does this hook.
RegisterLoadMapPostHook(function()
  skill_icon_tables.apply_status_effect_icons()
end)
