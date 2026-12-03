-- busted's global `assert` is this module, but the type checker keeps Lua's built-in type for the global.
local assert = require("luassert")
local status_bar_icons = require("status_bar_icons")

describe("assign_status_effects", function()
  it("assigns status effects from 254 downward", function()
    local assigned = status_bar_icons.assign_status_effects({}, 2)

    assert.are.same({ 254, 253 }, assigned)
  end)

  it("skips used status effects", function()
    local assigned = status_bar_icons.assign_status_effects({ [254] = true, [252] = true }, 2)

    assert.are.same({ 253, 251 }, assigned)
  end)

  it("never assigns 255", function()
    local assigned = status_bar_icons.assign_status_effects({ [254] = true }, 1)

    assert.are.same({ 253 }, assigned)
  end)

  it("raises an error when fewer status effects are free than needed", function()
    assert.error_matches(function()
      status_bar_icons.assign_status_effects({ [1] = true }, 254)
    end, "only 253 of the 254 status effects needed are free")
  end)
end)
