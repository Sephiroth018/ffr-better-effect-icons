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

-- Effect ids of `SKILL_EFFECT_DATA` rows; -1 is an unused slot.
local SLOW_EFFECT = 1001
local HASTE_EFFECT = 1002
local NO_STATUS_EFFECT_EFFECT = 1003
local UNKNOWN_EFFECT = 1004
local UNUSED_SLOT = -1
local NO_STATUS_EFFECT = 0

---@type table<integer, integer>
local STATUS_EFFECT_BY_EFFECT_ID = {
  [SLOW_EFFECT] = SLOW,
  [HASTE_EFFECT] = HASTE,
  [NO_STATUS_EFFECT_EFFECT] = NO_STATUS_EFFECT,
}

describe("list_status_effects", function()
  ---@type table<integer, true>
  local NO_SKIPPED_STATUS_EFFECTS = {}

  it("lists the effects' status effects in slot order", function()
    local status_effects = skill_icon_tag.list_status_effects(
      NO_STATUS_EFFECT,
      { HASTE_EFFECT, SLOW_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ HASTE, SLOW }, status_effects)
  end)

  it("lists the skill's own status effect first", function()
    local status_effects =
      skill_icon_tag.list_status_effects(SLOW, { HASTE_EFFECT }, STATUS_EFFECT_BY_EFFECT_ID, NO_SKIPPED_STATUS_EFFECTS)

    assert.are.same({ SLOW, HASTE }, status_effects)
  end)

  it("skips an unused slot", function()
    local status_effects = skill_icon_tag.list_status_effects(
      NO_STATUS_EFFECT,
      { UNUSED_SLOT, SLOW_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ SLOW }, status_effects)
  end)

  it("skips an unknown effect id", function()
    local status_effects = skill_icon_tag.list_status_effects(
      NO_STATUS_EFFECT,
      { UNKNOWN_EFFECT, SLOW_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ SLOW }, status_effects)
  end)

  it("skips an effect without a status effect", function()
    local status_effects = skill_icon_tag.list_status_effects(
      NO_STATUS_EFFECT,
      { NO_STATUS_EFFECT_EFFECT, SLOW_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ SLOW }, status_effects)
  end)

  it("skips the skill's own status effect when it's a skipped one", function()
    local status_effects = skill_icon_tag.list_status_effects(
      SLOW,
      { HASTE_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      { [SLOW] = true }
    )

    assert.are.same({ HASTE }, status_effects)
  end)

  it("skips an effect's status effect when it's a skipped one", function()
    local status_effects = skill_icon_tag.list_status_effects(
      NO_STATUS_EFFECT,
      { HASTE_EFFECT, SLOW_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      { [HASTE] = true }
    )

    assert.are.same({ SLOW }, status_effects)
  end)

  it("returns an empty list for a skill without status effects", function()
    local status_effects =
      skill_icon_tag.list_status_effects(NO_STATUS_EFFECT, {}, STATUS_EFFECT_BY_EFFECT_ID, NO_SKIPPED_STATUS_EFFECTS)

    assert.are.same({}, status_effects)
  end)
end)

describe("map_icon_tag_by_status_effect", function()
  ---@type table<integer, string>
  local TAG_NAME_BY_STATUS_EFFECT = {
    [SLOW] = "UI.Unit.Condition.Slow",
    [UNTAGGED] = "None",
  }

  ---@param status_effect integer
  ---@return string
  local function read_icon_tag(status_effect)
    return TAG_NAME_BY_STATUS_EFFECT[status_effect]
  end

  it("maps a status effect to its icon tag", function()
    local icon_tag_by_status_effect =
      skill_icon_tag.map_icon_tag_by_status_effect({ { status_effects = { SLOW } } }, read_icon_tag)

    assert.are.same({ [SLOW] = "UI.Unit.Condition.Slow" }, icon_tag_by_status_effect)
  end)

  it("leaves out a status effect whose tag reads None", function()
    local icon_tag_by_status_effect =
      skill_icon_tag.map_icon_tag_by_status_effect({ { status_effects = { UNTAGGED } } }, read_icon_tag)

    assert.are.same({}, icon_tag_by_status_effect)
  end)

  it("reads a status effect's tag once when several skills have it", function()
    local read_icon_tag_spy = spy.new(read_icon_tag)

    skill_icon_tag.map_icon_tag_by_status_effect(
      { { status_effects = { SLOW } }, { status_effects = { SLOW } } },
      read_icon_tag_spy
    )

    assert.spy(read_icon_tag_spy).was.called(1)
  end)
end)

describe("select_status_effect_icon_tag", function()
  for _, generic_tag in ipairs({ "UI.Skill.Action.Icon.Support", "UI.Skill.Action.Icon.BadStatus" }) do
    it("returns the status effect's tag for the generic icon " .. generic_tag, function()
      local selected_tag =
        skill_icon_tag.select_status_effect_icon_tag(generic_tag, { SLOW }, ICON_TAG_BY_STATUS_EFFECT)

      assert.are.equal("UI.Unit.Condition.Slow", selected_tag)
    end)
  end

  it("returns nil for a non-generic icon", function()
    local selected_tag =
      skill_icon_tag.select_status_effect_icon_tag("UI.Skill.Action.Icon.Attack", { SLOW }, ICON_TAG_BY_STATUS_EFFECT)

    assert.is_nil(selected_tag)
  end)

  it("returns nil for a skill without status effects", function()
    local selected_tag =
      skill_icon_tag.select_status_effect_icon_tag("UI.Skill.Action.Icon.Support", {}, ICON_TAG_BY_STATUS_EFFECT)

    assert.is_nil(selected_tag)
  end)

  it("skips a status effect without a tag", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.Support",
      { UNTAGGED, HASTE },
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.are.equal("UI.Unit.Condition.Haste", selected_tag)
  end)

  it("returns nil when no status effect has a tag", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.BadStatus",
      { UNTAGGED },
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.is_nil(selected_tag)
  end)

  it("returns the first status effect's tag when several have one", function()
    local selected_tag = skill_icon_tag.select_status_effect_icon_tag(
      "UI.Skill.Action.Icon.Support",
      { HASTE, SLOW },
      ICON_TAG_BY_STATUS_EFFECT
    )

    assert.are.equal("UI.Unit.Condition.Haste", selected_tag)
  end)
end)
