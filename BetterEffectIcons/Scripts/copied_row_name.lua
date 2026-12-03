local copied_row_name = {}

local COPIED_ROW_NAME_PREFIX = "BetterEffectIcons_"

---Builds the name of the row the mod adds for an icon tag.
---@param icon_tag string
---@return string
function copied_row_name.build(icon_tag)
  return COPIED_ROW_NAME_PREFIX .. icon_tag
end

---@param row_name string
---@return boolean
function copied_row_name.is_copied_row_name(row_name)
  return row_name:sub(1, #COPIED_ROW_NAME_PREFIX) == COPIED_ROW_NAME_PREFIX
end

return copied_row_name
