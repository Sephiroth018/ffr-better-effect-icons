-- What the development probes read from the game's objects the same way.

local dev_unreal = {}

---@param object UObject A valid object.
---@return string
function dev_unreal.read_class_name(object)
  return object:GetClass():GetFName():ToString()
end

---@generic T
---@param array TArray<T>
---@return T[]
function dev_unreal.list_elements(array)
  local elements = {}
  array:ForEach(function(_, element)
    elements[#elements + 1] = element:get()
  end)
  return elements
end

return dev_unreal
