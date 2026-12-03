local property_number = {}

---Checks that a number read from a game property is an integer, so that it can serve as a table key.
---@param value any A number read from a game property.
---@param description string Names the property in the error.
---@return integer
function property_number.read_integer(value, description)
  if math.type(value) ~= "integer" then
    error(("%s reads as %s, not as an integer"):format(description, tostring(value)))
  end
  return value
end

return property_number
