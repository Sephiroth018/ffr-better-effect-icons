-- A development listing of the skills whose icon is a status effect icon: those the mod swapped, since the game's own
-- skill icons never use a status effect icon's tag.

local copied_row_name = require("copied_row_name")
local dev_log = require("dev_log")
local game_objects = require("game.game_objects")
local property_number = require("property_number")

local skill_icon_census = {}

---A skill whose icon is a status effect icon.
---@class CensusIconSkill
---@field id integer
---@field name string
---@field icon_tag string

---Lists the skills by id; it reads the game's tables, so it runs on the game thread.
---@return CensusIconSkill[]? # nil when a table isn't loaded.
function skill_icon_census.list()
  local skill_table = game_objects.find_skill_table()
  local status_effect_icon_table = game_objects.find_status_effect_icon_table()
  if not (skill_table and status_effect_icon_table) then
    dev_log.write("skill icon listing skipped: a table isn't loaded")
    return nil
  end
  ---@type table<string, true?>
  local status_effect_icon_tags = {}
  status_effect_icon_table:ForEachRow(function(row_name, row)
    -- The mod's own rows there are copies of skill icons.
    if not copied_row_name.is_copied(row_name) then
      status_effect_icon_tags[row.Tag.TagName:ToString()] = true
    end
  end)
  ---@type CensusIconSkill[]
  local skills = {}
  skill_table:ForEachRow(function(row_name, row)
    local icon_tag = row.SkillIcon.TagName:ToString()
    if status_effect_icon_tags[icon_tag] then
      skills[#skills + 1] = {
        id = property_number.read_integer(row.ID, row_name .. ".ID"),
        name = row.Name:ToString(),
        icon_tag = icon_tag,
      }
    end
  end)
  table.sort(skills, function(a, b)
    return a.id < b.id
  end)
  return skills
end

---Logs the listing; it reads the game's tables, so it runs on the game thread.
function skill_icon_census.run()
  local skills = skill_icon_census.list()
  if not skills then
    return
  end
  for _, skill in ipairs(skills) do
    dev_log.write(("skill %d %s: icon %s"):format(skill.id, skill.name, skill.icon_tag))
  end
  dev_log.write(("skills with a status effect icon: %d"):format(#skills))
end

return skill_icon_census
