-- busted's global `assert` is this module, but the type checker keeps Lua's built-in type for the global.
local assert = require("luassert")
local resist_prediction = require("resist_prediction")

-- eResistance's values.
local HALVED = 2
local INVALID = 3

describe("select_resistance", function()
  for _, case in ipairs({
    { name = "a skill that deals damage", deals_damage = true, is_analysed = true, resistances = { 100 } },
    { name = "an enemy that isn't analysed", deals_damage = false, is_analysed = false, resistances = { 100 } },
    { name = "a skill without status effects", deals_damage = false, is_analysed = true, resistances = {} },
    { name = "no resistance to any status effect", deals_damage = false, is_analysed = true, resistances = { 0, 0 } },
  }) do
    it("returns nothing for " .. case.name, function()
      local resistance = resist_prediction.select_resistance(case.deals_damage, case.is_analysed, case.resistances)

      assert.is_nil(resistance)
    end)
  end

  for _, case in ipairs({
    { name = "a resistance between 0 and 100", resistances = { 50 }, expected = HALVED },
    { name = "immunity to every status effect", resistances = { 100, 100 }, expected = INVALID },
    {
      name = "immunity to one status effect and no resistance to another",
      resistances = { 100, 0 },
      expected = HALVED,
    },
    { name = "immunity to one status effect and resistance to another", resistances = { 100, 20 }, expected = HALVED },
  }) do
    it("returns " .. case.expected .. " for " .. case.name, function()
      local resistance = resist_prediction.select_resistance(false, true, case.resistances)

      assert.are.equal(case.expected, resistance)
    end)
  end
end)
