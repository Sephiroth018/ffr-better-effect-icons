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
