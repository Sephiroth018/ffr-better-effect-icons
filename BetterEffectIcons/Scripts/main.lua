local skill_icon_tables = require("skill_icon_tables")

-- The tables are loaded only with the first map, and the game may reload them on a map change.
ExecuteInGameThread(skill_icon_tables.apply_status_effect_icons)
-- UEngine::LoadMap runs on the game thread, and so does this hook.
RegisterLoadMapPostHook(skill_icon_tables.apply_status_effect_icons)
