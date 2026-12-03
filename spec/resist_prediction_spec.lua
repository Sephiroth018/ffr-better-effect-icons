-- busted's global `assert` is this module, but the type checker keeps Lua's built-in type for the global.
local assert = require("luassert")
local resist_prediction = require("resist_prediction")

-- eResistance's values.
local HALVED = 2
local INVALID = 3
local REFLECT = 5

-- eSkillAttributeType's values.
local ABILITY = 3
local MAGIC = 4
local ITEM = 6

describe("is_reflectable", function()
  for _, case in ipairs({
    { name = "magic", skill_attribute_type = MAGIC, is_reflect_penetration = false, expected = true },
    {
      name = "magic that penetrates Reflect",
      skill_attribute_type = MAGIC,
      is_reflect_penetration = true,
      expected = false,
    },
    { name = "an ability", skill_attribute_type = ABILITY, is_reflect_penetration = false, expected = false },
    { name = "an item", skill_attribute_type = ITEM, is_reflect_penetration = false, expected = false },
  }) do
    it("returns " .. tostring(case.expected) .. " for " .. case.name, function()
      local is_reflectable = resist_prediction.is_reflectable(case.skill_attribute_type, case.is_reflect_penetration)

      assert.are.equal(case.expected, is_reflectable)
    end)
  end
end)

describe("select_resistance", function()
  for _, case in ipairs({
    { name = "a skill that deals damage", deals_damage = true, is_analysed = true, resistances = { 100 } },
    { name = "an enemy that isn't analysed", deals_damage = false, is_analysed = false, resistances = { 100 } },
    { name = "a skill without status effects", deals_damage = false, is_analysed = true, resistances = {} },
    { name = "no resistance to any status effect", deals_damage = false, is_analysed = true, resistances = { 0, 0 } },
  }) do
    it("returns nothing for " .. case.name, function()
      local resistance =
        resist_prediction.select_resistance(false, case.deals_damage, case.is_analysed, case.resistances)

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
      local resistance = resist_prediction.select_resistance(false, false, true, case.resistances)

      assert.are.equal(case.expected, resistance)
    end)
  end

  for _, case in ipairs({
    { name = "a skill that deals damage", deals_damage = true, is_analysed = true, resistances = {} },
    { name = "an enemy that isn't analysed", deals_damage = false, is_analysed = false, resistances = { 0 } },
    { name = "immunity to every status effect", deals_damage = false, is_analysed = true, resistances = { 100 } },
  }) do
    it("returns Reflect for a reflected skill and " .. case.name, function()
      local resistance =
        resist_prediction.select_resistance(true, case.deals_damage, case.is_analysed, case.resistances)

      assert.are.equal(REFLECT, resistance)
    end)
  end
end)

describe("replaces_game_indication", function()
  for _, case in ipairs({
    { name = "Reflect", resistance = REFLECT, expected = true },
    { name = "Resisted", resistance = HALVED, expected = false },
    { name = "Immune", resistance = INVALID, expected = false },
  }) do
    it("returns " .. tostring(case.expected) .. " for " .. case.name, function()
      local replaces_game_indication = resist_prediction.replaces_game_indication(case.resistance)

      assert.are.equal(case.expected, replaces_game_indication)
    end)
  end
end)
