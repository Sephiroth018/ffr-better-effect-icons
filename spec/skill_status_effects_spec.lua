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

-- `eSkillTargetType` and `eRelation` values.
local SELF = 0
local SINGLE = 1
local GROUP = 2
local SKILL_TARGET = 6
local FRIENDLIES = 1
local ENEMIES = 2
local ALL = 3

---@type table<integer, integer>
local STATUS_EFFECT_BY_EFFECT_ID = {
  [SLOW_EFFECT] = SLOW,
  [HASTE_EFFECT] = HASTE,
  [NO_STATUS_EFFECT_EFFECT] = NO_STATUS_EFFECT,
}

---An entry that goes to the skill's target, as almost all do in the game.
---@param effect_id integer
---@return SkillEffectBundleEntry
local function on_target(effect_id)
  return { effect_id = effect_id, target_type = SKILL_TARGET, target_relation = FRIENDLIES }
end

---An entry that goes to the caster.
---@param effect_id integer
---@return SkillEffectBundleEntry
local function on_caster(effect_id)
  return { effect_id = effect_id, target_type = SELF, target_relation = FRIENDLIES }
end

describe("list_status_effects", function()
  ---@type table<integer, true>
  local NO_SKIPPED_STATUS_EFFECTS = {}

  ---@type { name: string, target_type: integer, target_relation: integer, expected: SkillStatusEffects }[]
  local TARGET_CASES = {
    {
      name = "SkillTarget with Friendlies",
      target_type = SKILL_TARGET,
      target_relation = FRIENDLIES,
      expected = { on_skill_target = { SLOW }, on_caster_side = {} },
    },
    {
      name = "Self",
      target_type = SELF,
      target_relation = FRIENDLIES,
      expected = { on_skill_target = {}, on_caster_side = { SLOW } },
    },
    {
      name = "Group with Friendlies",
      target_type = GROUP,
      target_relation = FRIENDLIES,
      expected = { on_skill_target = {}, on_caster_side = { SLOW } },
    },
    {
      name = "Group with Enemies",
      target_type = GROUP,
      target_relation = ENEMIES,
      expected = { on_skill_target = { SLOW }, on_caster_side = {} },
    },
    {
      name = "Group with All",
      target_type = GROUP,
      target_relation = ALL,
      expected = { on_skill_target = { SLOW }, on_caster_side = {} },
    },
    {
      name = "Single with Friendlies",
      target_type = SINGLE,
      target_relation = FRIENDLIES,
      expected = { on_skill_target = { SLOW }, on_caster_side = {} },
    },
  }
  for _, case in ipairs(TARGET_CASES) do
    it("lists the status effect of an entry with " .. case.name .. " in its list", function()
      local status_effects = skill_status_effects.list_status_effects(
        NO_STATUS_EFFECT,
        { { effect_id = SLOW_EFFECT, target_type = case.target_type, target_relation = case.target_relation } },
        STATUS_EFFECT_BY_EFFECT_ID,
        NO_SKIPPED_STATUS_EFFECTS
      )

      assert.are.same(case.expected, status_effects)
    end)
  end

  it("lists the effects' status effects in slot order", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      { on_target(HASTE_EFFECT), on_target(SLOW_EFFECT) },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ on_skill_target = { HASTE, SLOW }, on_caster_side = {} }, status_effects)
  end)

  it("lists the skill's own status effect first on the skill's target", function()
    local status_effects = skill_status_effects.list_status_effects(
      SLOW,
      { on_target(HASTE_EFFECT) },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ on_skill_target = { SLOW, HASTE }, on_caster_side = {} }, status_effects)
  end)

  it("skips an unused slot", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      { on_target(UNUSED_SLOT), on_caster(SLOW_EFFECT) },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ on_skill_target = {}, on_caster_side = { SLOW } }, status_effects)
  end)

  it("skips an unknown effect id", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      { on_target(UNKNOWN_EFFECT), on_target(SLOW_EFFECT) },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ on_skill_target = { SLOW }, on_caster_side = {} }, status_effects)
  end)

  it("skips an effect without a status effect", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      { on_caster(NO_STATUS_EFFECT_EFFECT), on_target(SLOW_EFFECT) },
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ on_skill_target = { SLOW }, on_caster_side = {} }, status_effects)
  end)

  it("skips the skill's own status effect when it's a skipped one", function()
    local status_effects = skill_status_effects.list_status_effects(
      SLOW,
      { on_target(HASTE_EFFECT) },
      STATUS_EFFECT_BY_EFFECT_ID,
      { [SLOW] = true }
    )

    assert.are.same({ on_skill_target = { HASTE }, on_caster_side = {} }, status_effects)
  end)

  it("skips an effect's status effect when it's a skipped one", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      { on_caster(HASTE_EFFECT), on_target(SLOW_EFFECT) },
      STATUS_EFFECT_BY_EFFECT_ID,
      { [HASTE] = true }
    )

    assert.are.same({ on_skill_target = { SLOW }, on_caster_side = {} }, status_effects)
  end)

  it("returns empty lists for a skill without status effects", function()
    local status_effects = skill_status_effects.list_status_effects(
      NO_STATUS_EFFECT,
      {},
      STATUS_EFFECT_BY_EFFECT_ID,
      NO_SKIPPED_STATUS_EFFECTS
    )

    assert.are.same({ on_skill_target = {}, on_caster_side = {} }, status_effects)
  end)
end)

describe("is_listed", function()
  ---@type table<integer, true>
  local SKIPPED_STATUS_EFFECTS = { [HASTE] = true }

  ---@type { name: string, status_effect: integer, expected: boolean }[]
  local CASES = {
    { name = "lists a status effect that isn't skipped", status_effect = SLOW, expected = true },
    { name = "doesn't list a skipped status effect", status_effect = HASTE, expected = false },
    { name = "doesn't list the status effect that means none", status_effect = NO_STATUS_EFFECT, expected = false },
  }

  for _, case in ipairs(CASES) do
    it(case.name, function()
      local is_listed = skill_status_effects.is_listed(case.status_effect, SKIPPED_STATUS_EFFECTS)

      assert.are.equal(case.expected, is_listed)
    end)
  end
end)
