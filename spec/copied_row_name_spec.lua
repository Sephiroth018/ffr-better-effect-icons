-- busted's global `assert` is this module, but the type checker keeps Lua's built-in type for the global.
local assert = require("luassert")
local copied_row_name = require("copied_row_name")

describe("build", function()
  it("prefixes the icon tag with the mod's name", function()
    local row_name = copied_row_name.build("UI.Unit.Condition.Slow")

    assert.are.equal("BetterEffectIcons_UI.Unit.Condition.Slow", row_name)
  end)
end)

describe("is_copied_row_name", function()
  it("recognises a built row name", function()
    local row_name = copied_row_name.build("UI.Unit.Condition.Slow")

    assert.is_true(copied_row_name.is_copied_row_name(row_name))
  end)

  local other_row_names = {
    { case = "a game row name", row_name = "UI.Unit.Condition.Slow" },
    { case = "a row name that holds the prefix later", row_name = "Copy_BetterEffectIcons_UI.Unit.Condition.Slow" },
  }
  for _, other in ipairs(other_row_names) do
    it("doesn't recognise " .. other.case, function()
      assert.is_false(copied_row_name.is_copied_row_name(other.row_name))
    end)
  end
end)
