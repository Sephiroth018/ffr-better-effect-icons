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

-- eRelation's values.
local FRIENDLIES = 1
local ENEMIES = 2

---@param resistances integer[]
---@return fun(): integer[]
local function read(resistances)
  return function()
    return resistances
  end
end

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
    {
      name = "a skill that deals damage",
      is_game_indication_shown = false,
      deals_damage = true,
      is_analysed = true,
      resistances = { 100 },
    },
    {
      name = "an enemy that isn't analysed",
      is_game_indication_shown = false,
      deals_damage = false,
      is_analysed = false,
      resistances = { 100 },
    },
    {
      name = "a skill without status effects",
      is_game_indication_shown = false,
      deals_damage = false,
      is_analysed = true,
      resistances = {},
    },
    {
      name = "no resistance to any status effect",
      is_game_indication_shown = false,
      deals_damage = false,
      is_analysed = true,
      resistances = { 0, 0 },
    },
    {
      name = "a resistance while the game shows an indication",
      is_game_indication_shown = true,
      deals_damage = false,
      is_analysed = true,
      resistances = { 50 },
    },
    {
      name = "immunity to every status effect while the game shows an indication",
      is_game_indication_shown = true,
      deals_damage = false,
      is_analysed = true,
      resistances = { 100 },
    },
  }) do
    it("returns nothing for " .. case.name, function()
      local resistance = resist_prediction.select_resistance(
        false,
        case.is_game_indication_shown,
        case.deals_damage,
        case.is_analysed,
        read(case.resistances)
      )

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
      local resistance = resist_prediction.select_resistance(false, false, false, true, read(case.resistances))

      assert.are.equal(case.expected, resistance)
    end)
  end

  for _, case in ipairs({
    {
      name = "a skill that deals damage",
      is_game_indication_shown = false,
      deals_damage = true,
      is_analysed = true,
      resistances = {},
    },
    {
      name = "an enemy that isn't analysed",
      is_game_indication_shown = false,
      deals_damage = false,
      is_analysed = false,
      resistances = { 0 },
    },
    {
      name = "immunity to every status effect",
      is_game_indication_shown = false,
      deals_damage = false,
      is_analysed = true,
      resistances = { 100 },
    },
    {
      name = "the game showing an indication",
      is_game_indication_shown = true,
      deals_damage = true,
      is_analysed = true,
      resistances = {},
    },
  }) do
    it("returns Reflect for a reflected skill and " .. case.name, function()
      local resistance = resist_prediction.select_resistance(
        true,
        case.is_game_indication_shown,
        case.deals_damage,
        case.is_analysed,
        read(case.resistances)
      )

      assert.are.equal(REFLECT, resistance)
    end)
  end

  for _, case in ipairs({
    {
      name = "a reflected skill",
      is_reflected = true,
      is_game_indication_shown = false,
      deals_damage = false,
      is_analysed = true,
    },
    {
      name = "the game showing an indication",
      is_reflected = false,
      is_game_indication_shown = true,
      deals_damage = false,
      is_analysed = true,
    },
    {
      name = "a skill that deals damage",
      is_reflected = false,
      is_game_indication_shown = false,
      deals_damage = true,
      is_analysed = true,
    },
    {
      name = "an enemy that isn't analysed",
      is_reflected = false,
      is_game_indication_shown = false,
      deals_damage = false,
      is_analysed = false,
    },
  }) do
    it("doesn't read the resistances for " .. case.name, function()
      local read_resistances = spy.new(read({ 100 }))

      resist_prediction.select_resistance(
        case.is_reflected,
        case.is_game_indication_shown,
        case.deals_damage,
        case.is_analysed,
        read_resistances
      )

      assert.spy(read_resistances).was.called(0)
    end)
  end
end)

describe("plan_draw", function()
  for _, case in ipairs({
    {
      name = "a displayed prediction that shows the looks",
      is_displayed = true,
      shows_looks = true,
      sets_looks = false,
      sets_display = false,
    },
    {
      name = "a displayed prediction that shows other looks",
      is_displayed = true,
      shows_looks = false,
      sets_looks = true,
      sets_display = false,
    },
    {
      name = "a hidden prediction that holds the looks",
      is_displayed = false,
      shows_looks = true,
      sets_looks = true,
      sets_display = true,
    },
    {
      name = "a hidden prediction that holds other looks",
      is_displayed = false,
      shows_looks = false,
      sets_looks = true,
      sets_display = true,
    },
  }) do
    it(
      ("sets the looks: %s, bDisplay: %s, for %s"):format(
        tostring(case.sets_looks),
        tostring(case.sets_display),
        case.name
      ),
      function()
        local sets_looks, sets_display = resist_prediction.plan_draw(case.is_displayed, case.shows_looks)

        assert.are.same({ case.sets_looks, case.sets_display }, { sets_looks, sets_display })
      end
    )
  end
end)

describe("shows_party_member_reflect", function()
  it("returns true for a party member with Reflect while a reflectable skill is focused", function()
    local shows_reflect = resist_prediction.shows_party_member_reflect(FRIENDLIES, true, true)

    assert.is_true(shows_reflect)
  end)

  for _, case in ipairs({
    { name = "an enemy", relation = ENEMIES, has_reflect = true, is_skill_reflectable = true },
    {
      name = "a party member without Reflect",
      relation = FRIENDLIES,
      has_reflect = false,
      is_skill_reflectable = true,
    },
    {
      name = "a skill that isn't reflectable",
      relation = FRIENDLIES,
      has_reflect = true,
      is_skill_reflectable = false,
    },
  }) do
    it("returns false for " .. case.name, function()
      local shows_reflect =
        resist_prediction.shows_party_member_reflect(case.relation, case.has_reflect, case.is_skill_reflectable)

      assert.is_false(shows_reflect)
    end)
  end
end)
