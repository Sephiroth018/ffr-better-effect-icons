-- Describes every field of a struct or an object by walking its type's properties, for the probe's dumps of rows the
-- game's types don't name.

local field_dump = {}

-- The property types UE4SS reads as a Lua number or boolean; an enum reads as its number.
local PLAIN_PROPERTY_TYPES = {
  PropertyTypes.Int8Property,
  PropertyTypes.Int16Property,
  PropertyTypes.IntProperty,
  PropertyTypes.Int64Property,
  PropertyTypes.ByteProperty,
  PropertyTypes.UInt16Property,
  PropertyTypes.UIntProperty,
  PropertyTypes.UInt64Property,
  PropertyTypes.FloatProperty,
  PropertyTypes.BoolProperty,
  PropertyTypes.EnumProperty,
}
-- The property types UE4SS reads as an object with `ToString`.
local STRING_PROPERTY_TYPES = {
  PropertyTypes.NameProperty,
  PropertyTypes.StrProperty,
  PropertyTypes.TextProperty,
}

---@param property Property
---@param property_types PropertyTypes[]
---@return boolean
local function is_any_of(property, property_types)
  for _, property_type in ipairs(property_types) do
    if property:IsA(property_type) then
      return true
    end
  end
  return false
end

---Whether the probe reads the property's value; UE4SS raises an error on reading a type it can't convert, so this is
---decided from the property before the read.
---@param property Property
---@return boolean
local function is_readable(property)
  if property:IsA(PropertyTypes.ArrayProperty) then
    return is_readable((property --[[@as ArrayProperty]]):GetInner())
  end
  return property:IsA(PropertyTypes.StructProperty)
    or is_any_of(property, PLAIN_PROPERTY_TYPES)
    or is_any_of(property, STRING_PROPERTY_TYPES)
end

---Lists a struct's or class's properties, its super structs' first, each name once.
---@param struct_type UStruct
---@return Property[]
local function list_properties(struct_type)
  ---@type UStruct[]
  local chain = {}
  local current = struct_type
  while current and current:IsValid() do
    table.insert(chain, 1, current)
    current = current:GetSuperStruct()
  end
  ---@type Property[]
  local properties = {}
  ---@type table<string, true>
  local seen_names = {}
  for _, struct_in_chain in ipairs(chain) do
    struct_in_chain:ForEachProperty(function(property)
      local name = property:GetFName():ToString()
      if not seen_names[name] then
        seen_names[name] = true
        properties[#properties + 1] = property
      end
    end)
  end
  return properties
end

-- A value's type follows from its property, known only at run time: hence `any` and the casts below.
---@param property Property A readable property.
---@param value any The property's value, not nil.
---@return string
local function describe_value(property, value)
  if property:IsA(PropertyTypes.ArrayProperty) then
    local inner = (property --[[@as ArrayProperty]]):GetInner()
    local elements = {}
    -- An array property's value is a TArray of its inner property's values.
    (value --[[@as TArray<any>]]):ForEach(function(_, element)
      elements[#elements + 1] = describe_value(inner, element:get())
    end)
    return "[" .. table.concat(elements, ", ") .. "]"
  end
  if property:IsA(PropertyTypes.StructProperty) then
    return "{"
      .. table.concat(field_dump.describe_fields((property --[[@as StructProperty]]):GetStruct(), value), ", ")
      .. "}"
  end
  if is_any_of(property, STRING_PROPERTY_TYPES) then
    -- Names, strings and texts read as FName, FString and FText, which all have ToString.
    return (value --[[@as FName|FString|FText]]):ToString()
  end
  return tostring(value)
end

---Describes each field as `name = value`; a field of a type the probe doesn't read shows its type's name in angle
---brackets.
---@param struct_type UStruct The struct's type or the object's class.
---@param container table A struct or an object of that type, whose fields UE4SS reads by name.
---@return string[]
function field_dump.describe_fields(struct_type, container)
  local fields = {}
  for _, property in ipairs(list_properties(struct_type)) do
    local name = property:GetFName():ToString()
    local description
    if is_readable(property) then
      local value = container[name]
      -- UE4SS reads nil for a name it doesn't resolve on the struct or object.
      description = value == nil and "nil" or describe_value(property, value)
    else
      -- A property's full name starts with its class's name (FField::GetFullName).
      description = "<" .. property:GetFullName():match("^%S+") .. ">"
    end
    fields[#fields + 1] = name .. " = " .. description
  end
  return fields
end

return field_dump
