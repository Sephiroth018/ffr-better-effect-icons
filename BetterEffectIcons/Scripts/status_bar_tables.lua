local game_objects = require("game_objects")
local mod_log = require("mod_log")

local status_bar_tables = {}

-- eUnitStatusCondition::Deffence, which the skill Defend applies; the game hides its icon.
local DEFEND_STATUS_EFFECT = 36
local DEFEND_ICON_TAG = "UI.Unit.Condition.Guard"
-- Two thirds of the 64 pixels of the icons the mod shows on the status bar: they fill their texture, while the
-- game's status badges fill about half of theirs, so this shows them at about the badges' size.
local STATUS_BAR_ICON_SIZE = 43

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect integer `eUnitStatusCondition`.
---@return boolean # Whether the map has an entry for the status effect.
local function switch_on_display(data_asset, status_effect)
  local is_found = false
  data_asset.OverrideConditionPropertyMap:ForEach(function(key, value)
    if key:get() == status_effect then
      local entry = value:get() --[[@as FUIStatusConditionOverrideProperty]]
      entry.bIsDisplay = true
      is_found = true
      return true
    end
  end)
  return is_found
end

---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@param icon_tag string
---@return boolean # Whether the table has a row with the icon tag.
local function resize_icon(status_effect_icon_table, icon_tag)
  local is_found = false
  status_effect_icon_table:ForEachRow(function(_, row)
    if row.Tag.TagName:ToString() == icon_tag then
      -- Written through the full path from the row, the form confirmed to change the row in place.
      row.Brush.ImageSize.X = STATUS_BAR_ICON_SIZE
      row.Brush.ImageSize.Y = STATUS_BAR_ICON_SIZE
      is_found = true
      return true
    end
  end)
  return is_found
end

---@param data_asset UCPP_DA_UI_StatusCondition
---@param status_effect_icon_table GameDataTable<FGameplayTagBrush>
---@param status_effect integer `eUnitStatusCondition`.
---@param icon_tag string
---@return boolean # Whether the status effect's icon now shows.
local function show_status_effect_icon(data_asset, status_effect_icon_table, status_effect, icon_tag)
  if not switch_on_display(data_asset, status_effect) then
    mod_log.write(("status effect %d has no display entry, its icon stays hidden"):format(status_effect))
    return false
  end
  if not resize_icon(status_effect_icon_table, icon_tag) then
    mod_log.write(("no status effect icon is tagged %s, status effect %d shows none"):format(icon_tag, status_effect))
    return false
  end
  return true
end

---Shows the icons of status effects the game hides on a unit's status bar, at about the size of the game's status
---icons. Changes nothing when the data asset or the table isn't loaded; safe to run any number of times.
function status_bar_tables.show_status_effect_icons()
  local data_asset = game_objects.find_status_effect_data_asset()
  local status_effect_icon_table = game_objects.find_status_effect_icon_table()
  if not (data_asset and status_effect_icon_table) then
    mod_log.write("nothing changed on the status bar")
    return
  end

  local shown_count = 0
  if show_status_effect_icon(data_asset, status_effect_icon_table, DEFEND_STATUS_EFFECT, DEFEND_ICON_TAG) then
    shown_count = shown_count + 1
  end
  mod_log.write(("showing %d status effect icons on the status bar"):format(shown_count))
end

return status_bar_tables
