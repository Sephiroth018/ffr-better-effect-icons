-- busted's global `assert` is this module, but the type checker keeps Lua's built-in type for the global.
local assert = require("luassert")
local skill_status_effects = require("skill_status_effects")

-- The game's status effect numbers (`eUnitStatusCondition`).
local SLOW = 12
local HASTE = 33
local NO_STATUS_EFFECT = 0

-- Effect ids of `SKILL_EFFECT_DATA` rows; -1 is an unused slot.
local SLOW_EFFECT = 1001
local HASTE_EFFECT = 1002
local NO_STATUS_EFFECT_EFFECT = 1003
local UNKNOWN_EFFECT = 1004
local UNUSED_SLOT = -1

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
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      { HASTE_EFFECT, SLOW_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ HASTE, SLOW }, status_effects)
  end)

  it("lists the skill's own status effect first", function()
    local status_effects = skill_status_effects.list_status_effects(
      SLOW,
      { HASTE_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ SLOW, HASTE }, status_effects)
  end)

  it("skips an unused slot", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      { UNUSED_SLOT, SLOW_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ SLOW }, status_effects)
  end)

  it("skips an unknown effect id", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      { UNKNOWN_EFFECT, SLOW_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ SLOW }, status_effects)
  end)

  it("skips an effect without a status effect", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      { NO_STATUS_EFFECT_EFFECT, SLOW_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ SLOW }, status_effects)
  end)

  it("skips the skill's own status effect when it's a skipped one", function()
    local status_effects = skill_status_effects.list_status_effects(
      SLOW,
      { HASTE_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      { [SLOW] = true }
    )

    assert.are.same({ HASTE }, status_effects)
  end)

  it("skips an effect's status effect when it's a skipped one", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      { HASTE_EFFECT, SLOW_EFFECT },
      STATUS_EFFECT_BY_EFFECT_ID,
      { [HASTE] = true }
    )

    assert.are.same({ SLOW }, status_effects)
  end)

  it("returns an empty list for a skill without status effects", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      {},
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({}, status_effects)
  end)
end)
