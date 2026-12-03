local copied_row_name = require("copied_row_name")
local game_objects = require("game_objects")
local mod_log = require("mod_log")
local skill_icon_tag = require("skill_icon_tag")
local skill_status_effect_tables = require("skill_status_effect_tables")

local skill_icon_tables = {}

-- The share of a status effect texture cropped off each edge, so that its badge, which spans about half of the
-- texture, shows at about the size of the game's skill icons.
local STATUS_EFFECT_ICON_CROP = 0.10

---Copies the status effect icon rows the skill icon table lacks, with their icons cropped. Leaves out the mod's own
---rows, which are copies of skill icons.
---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@param skill_icon_table GameDataTable<FGameplayTagBrush>
---@return integer # The number of copied rows.
local function copy_status_effect_icon_rows(status_effect_icon_table, skill_icon_table)
  local copied_count = 0
  status_effect_icon_table:ForEachRow(function(status_effect_icon_row_name, row)
    if copied_row_name.is_copied(status_effect_icon_row_name) then
      return
    end
    local row_name = copied_row_name.build(row.Tag.TagName:ToString())
    if not skill_icon_table:FindRow(row_name) then
      skill_icon_table:AddRow(row_name, row)
      local copied_row = skill_icon_table:FindRow(row_name)
      if not copied_row then
        error(row_name .. " is missing from the skill icon table right after it was added")
      end
      -- Written through the full path from the row, the form confirmed to change the row in place.
      copied_row.Brush.UVRegion.min.X = STATUS_EFFECT_ICON_CROP
      copied_row.Brush.UVRegion.min.Y = STATUS_EFFECT_ICON_CROP
      copied_row.Brush.UVRegion.max.X = 1 - STATUS_EFFECT_ICON_CROP
      copied_row.Brush.UVRegion.max.Y = 1 - STATUS_EFFECT_ICON_CROP
      copied_row.Brush.UVRegion.bIsValid = true
      copied_count = copied_count + 1
    end
  end)
  return copied_count
end

---Copies the status effect icons into the skill icon table and gives every skill with a generic icon its status
---effect's icon. Changes nothing when a table or the data asset isn't loaded; safe to run any number of times.
---@param skipped_status_effects table<integer, true> Status effects that give no skill an icon.
function skill_icon_tables.apply_status_effect_icons(skipped_status_effects)
  local skill_table = game_objects.find_skill_table()
  local skill_effect_table = game_objects.find_skill_effect_table()
  local status_effect_icon_table = game_objects.find_status_effect_icon_table()
  local skill_icon_table = game_objects.find_skill_icon_table()
  local data_asset = game_objects.find_status_effect_data_asset()
  if not (skill_table and skill_effect_table and status_effect_icon_table and skill_icon_table and data_asset) then
    mod_log.write("nothing changed")
    return
  end

  local copied_count = copy_status_effect_icon_rows(status_effect_icon_table, skill_icon_table)
  local skills = skill_status_effect_tables.list(skill_table, skill_effect_table, skipped_status_effects)
  local icon_tag_by_status_effect = skill_icon_tag.map_icon_tag_by_status_effect(skills, function(status_effect)
    return data_asset:GetStatusConditionProperty(status_effect).IconTag.TagName:ToString()
  end)
  local changed_count = 0
  for _, skill in ipairs(skills) do
    local icon_tag = skill_icon_tag.select_status_effect_icon_tag(
      skill.row.SkillIcon.TagName:ToString(),
      skill.status_effects,
      icon_tag_by_status_effect
    )
    if icon_tag then
      skill.row.SkillIcon.TagName = FName(icon_tag)
      changed_count = changed_count + 1
    end
  end
  mod_log.write(
    ("copied %d icon rows, changed the icon of %d of %d skills"):format(copied_count, changed_count, #skills)
  )
end

return skill_icon_tables
