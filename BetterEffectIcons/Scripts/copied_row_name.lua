local copied_row_name = {}

local PREFIX = "BetterEffectIcons_"

---Builds the name of the row the mod adds for an icon tag.
---@param icon_tag string
---@return string
function copied_row_name.build(icon_tag)
  return PREFIX .. icon_tag
end

---@param row_name string
---@return boolean
function copied_row_name.is_copied(row_name)
  return row_name:sub(1, #PREFIX) == PREFIX
end

return copied_row_name
