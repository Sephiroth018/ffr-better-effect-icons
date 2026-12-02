-- busted's global `assert` is this module, but the type checker keeps Lua's built-in type for the global.
local assert = require("luassert")
local mod_log = require("mod_log")

describe("write", function()
  it("prints the message with the mod's prefix and a line end", function()
    -- busted reverts a stub made inside a test when the test ends.
    local print_stub = stub(_G, "print")

    mod_log.write("copied 3 icon rows")

    assert.stub(print_stub).called_with("[BetterEffectIcons] copied 3 icon rows\n")
  end)
end)
