-- busted's global `assert` is this module, but the type checker keeps Lua's built-in type for the global.
local assert = require("luassert")
local mod_version = require("mod_version")

describe("mod_version", function()
  it("has SemVer's three-number form", function()
    assert.matches("^%d+%.%d+%.%d+$", mod_version.current)
  end)
end)
