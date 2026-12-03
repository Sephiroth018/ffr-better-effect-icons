-- busted's global `assert` is this module, but the type checker keeps Lua's built-in type for the global.
local assert = require("luassert")
local property_number = require("property_number")

describe("read_integer", function()
  it("returns an integer unchanged", function()
    local integer = property_number.read_integer(36, "Row.statusCondition")

    assert.are.equal(36, integer)
  end)

  for _, case in ipairs({
    { name = "a float", value = 36.0 },
    { name = "nil", value = nil },
    { name = "a string", value = "36" },
  }) do
    it("raises an error naming the property for " .. case.name, function()
      assert.error_matches(function()
        property_number.read_integer(case.value, "Row.statusCondition")
      end, "Row%.statusCondition reads as .+, not as an integer")
    end)
  end
end)
