-- busted's global `assert` is this module, but the type checker keeps Lua's built-in type for the global.
local assert = require("luassert")
local skill_icon_tag = require("skill_icon_tag")

-- The game's status effect numbers (`eUnitStatusCondition`); 13 has no icon tag.
local SLOW = 12
local HASTE = 33
local UNTAGGED = 13

---@type table<integer, string>
local ICON_TAG_BY_STATUS_EFFECT = {
  [SLOW] = "UI.Unit.Condition.Slow",
  [HASTE] = "UI.Unit.Condition.Haste",
}

---Status effects that all go to the skill's target.
---@param status_effects integer[]
---@return SkillStatusEffects
local function on_target(status_effects)
  return { on_skill_target = status_effects, on_caster_side = {} }
end

describe("map_icon_tag_by_status_effect", function()
  ---@type table<integer, string>
  local TAG_NAME_BY_STATUS_EFFECT = {
    [SLOW] = "UI.Unit.Condition.Slow",
    [HASTE] = "UI.Unit.Condition.Haste",
    [UNTAGGED] = "None",
  }

  ---@param status_effect integer
  ---@return string
  local function read_icon_tag(status_effect)
    return TAG_NAME_BY_STATUS_EFFECT[status_effect]
  end

  it("maps a status effect to its icon tag", function()
    local icon_tag_by_status_effect =
      skill_icon_tag.map_icon_tag_by_status_effect({ { status_effects = on_target({ SLOW }) } }, read_icon_tag)

    assert.are.same({ [SLOW] = "UI.Unit.Condition.Slow" }, icon_tag_by_status_effect)
  end)

  it("maps the status effects of both the skill's target and the caster's side", function()
    local icon_tag_by_status_effect = skill_icon_tag.map_icon_tag_by_status_effect(
      { { status_effects = { on_skill_target = { SLOW }, on_caster_side = { HASTE } } } },
      read_icon_tag
    )

    assert.are.same(
      { [SLOW] = "UI.Unit.Condition.Slow", [HASTE] = "UI.Unit.Condition.Haste" },
      icon_tag_by_status_effect
    )
  end)

  it("leaves out a status effect whose tag reads None", function()
    local icon_tag_by_status_effect =
      skill_icon_tag.map_icon_tag_by_status_effect({ { status_effects = on_target({ UNTAGGED }) } }, read_icon_tag)

    assert.are.same({}, icon_tag_by_status_effect)
  end)

  it("reads a status effect's tag once when several skills have it", function()
    local read_icon_tag_spy = spy.new(read_icon_tag)

    skill_icon_tag.map_icon_tag_by_status_effect(
      { { status_effects = on_target({ SLOW }) }, { status_effects = on_target({ SLOW }) } },
      read_icon_tag_spy
    )

    assert.spy(read_icon_tag_spy).was.called(1)
  end)
end)

describe("select_status_effect_icon_tag", function()
  for _, generic_tag in ipairs({
    "UI.Skill.Action.Icon.Support",
    "UI.Skill.Action.Icon.BadStatus",
    "UI.Skill.Command.Icon.Support",
  }) do
    it("returns the status effect's tag for the generic icon " .. generic_tag, function()
      local selected_tag =
        skill_icon_tag.select_status_effect_icon_tag(generic_tag, on_target({ SLOW }), ICON_TAG_BY_STATUS_EFFECT)

      assert.are.equal("UI.Unit.Condition.Slow", selected_tag)
    end)
  end

  it("returns nil for a non-generic icon", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.Attack",
      on_target({ SLOW }),
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.is_nil(selected_tag)
  end)

  it("returns nil for a skill without status effects", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.Support",
      on_target({}),
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.is_nil(selected_tag)
  end)

  it("skips a status effect without a tag", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.Support",
      on_target({ UNTAGGED, HASTE }),
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.are.equal("UI.Unit.Condition.Haste", selected_tag)
  end)

  it("returns nil when no status effect has a tag", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.BadStatus",
      { on_skill_target = { UNTAGGED }, on_caster_side = { UNTAGGED } },
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.is_nil(selected_tag)
  end)

  it("returns the first status effect's tag when several have one", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.Support",
      on_target({ HASTE, SLOW }),
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.are.equal("UI.Unit.Condition.Haste", selected_tag)
  end)

  it("prefers a status effect on the skill's target over one on the caster's side", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.BadStatus",
      { on_skill_target = { SLOW }, on_caster_side = { HASTE } },
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.are.equal("UI.Unit.Condition.Slow", selected_tag)
  end)

  it("falls back to the caster's side when the skill's target's status effects have no tag", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.Support",
      { on_skill_target = { UNTAGGED }, on_caster_side = { HASTE } },
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.are.equal("UI.Unit.Condition.Haste", selected_tag)
  end)

  it("falls back to the caster's side when the skill's target gets no status effect", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.Support",
      { on_skill_target = {}, on_caster_side = { HASTE } },
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.are.equal("UI.Unit.Condition.Haste", selected_tag)
  end)
end)
