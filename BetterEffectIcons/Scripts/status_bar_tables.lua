local game_objects = require("game_objects")
local mod_log = require("mod_log")

local status_bar_tables = {}

-- eUnitStatusCondition::Deffence, which the skill Defend applies; the game hides its icon.
local DEFEND_STATUS_EFFECT = 36
local DEFEND_ICON_TAG = "UI.Unit.Condition.Guard"
-- Two thirds of the texture's 64 pixels: the shield fills its texture, while the status badges fill about half of
-- theirs, so this shows it at about their size.
local DEFEND_ICON_SIZE = 43

---@param data_asset UCPP_DA_UI_StatusCondition
---@return boolean # Whether the map has an entry for the status effect.
local function switch_on_defend_display(data_asset)
  local is_found = false
  data_asset.OverrideConditionPropertyMap:ForEach(function(key, value)
    if key:get() == DEFEND_STATUS_EFFECT then
      local entry = value:get() --[[@as FUIStatusConditionOverrideProperty]]
      entry.bIsDisplay = true
      is_found = true
      return true
    end
  end)
  return is_found
end

---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@return boolean # Whether the table has a row with the icon tag.
local function resize_defend_icon(status_effect_icon_table)
  local is_found = false
  status_effect_icon_table:ForEachRow(function(_, row)
    if row.Tag.TagName:ToString() == DEFEND_ICON_TAG then
      -- Written through the full path from the row, the form confirmed to change the row in place.
      row.Brush.ImageSize.X = DEFEND_ICON_SIZE
      row.Brush.ImageSize.Y = DEFEND_ICON_SIZE
      is_found = true
      return true
    end
  end)
  return is_found
end

---Shows the icon of Defend on a defending unit's status bar, at about the size of the other status icons. Changes
---nothing when the data asset or the table isn't loaded; safe to run any number of times.
function status_bar_tables.show_defend_status_effect()
  local data_asset = game_objects.find_status_effect_data_asset()
  local status_effect_icon_table = game_objects.find_status_effect_icon_table()
  if not (data_asset and status_effect_icon_table) then
    mod_log.write("nothing changed on the status bar")
    return
  end

  if not switch_on_defend_display(data_asset) then
    mod_log.write(("status effect %d has no display entry, its icon stays hidden"):format(DEFEND_STATUS_EFFECT))
    return
  end
  if not resize_defend_icon(status_effect_icon_table) then
    mod_log.write(("no status effect icon is tagged %s, Defend's icon keeps its size"):format(DEFEND_ICON_TAG))
    return
  end
  mod_log.write("showing the icon of Defend on the status bar")
end

return status_bar_tables
