-- busted's global `assert` is this module, but the type checker keeps Lua's built-in type for the global.
local assert = require("luassert")
local status_bar_icons = require("status_bar_icons")

-- eSkillEffectType values: AddElement, AddElementWhenNoneElement, and one that adds no element.
local ADD_ELEMENT = 17
local ADD_ELEMENT_WHEN_NONE_ELEMENT = 66
local OTHER_EFFECT_TYPE = 1
-- eElement::Fire.
local FIRE = 1
-- The effect id of Focus, which has an icon.
local FOCUS_EFFECT_ID = 12907
-- An effect id without an icon.
local OTHER_EFFECT_ID = 1

---@param parameters integer[]
---@return fun(): integer[]
local function read(parameters)
  return function()
    return parameters
  end
end

describe("find_icon", function()
  it("returns the icon with the row's effect id", function()
    local icon = status_bar_icons.find_icon(FOCUS_EFFECT_ID, OTHER_EFFECT_TYPE, read({}))

    assert.are.same({ kind = "effect_id", icon_tag = "UI.Skill.Command.Icon.Skill", effect_id = FOCUS_EFFECT_ID }, icon)
  end)

  for _, case in ipairs({
    { name = "AddElement", effect_type = ADD_ELEMENT },
    { name = "AddElementWhenNoneElement", effect_type = ADD_ELEMENT_WHEN_NONE_ELEMENT },
  }) do
    it("returns the element's icon for an " .. case.name .. " row not limited to a skill", function()
      local icon = status_bar_icons.find_icon(OTHER_EFFECT_ID, case.effect_type, read({ FIRE, -1 }))

      assert.are.same({ kind = "element", icon_tag = "UI.Skill.Action.Icon.Fire", element = FIRE }, icon)
    end)
  end

  it("returns nil for an element enhancement limited to a skill", function()
    local icon = status_bar_icons.find_icon(OTHER_EFFECT_ID, ADD_ELEMENT, read({ FIRE, 400490 }))

    assert.is_nil(icon)
  end)

  it("returns nil for a row of another effect type", function()
    local icon = status_bar_icons.find_icon(OTHER_EFFECT_ID, OTHER_EFFECT_TYPE, read({ 30, -1 }))

    assert.is_nil(icon)
  end)

  it("returns nil for an element without an icon", function()
    local icon = status_bar_icons.find_icon(OTHER_EFFECT_ID, ADD_ELEMENT, read({ 0, -1 }))

    assert.is_nil(icon)
  end)

  it("returns nil for a row of another effect type whose first parameter is an element", function()
    local icon = status_bar_icons.find_icon(OTHER_EFFECT_ID, OTHER_EFFECT_TYPE, read({ FIRE, -1 }))

    assert.is_nil(icon)
  end)

  it("doesn't read the parameters of a row of another effect type", function()
    local read_parameters = spy.new(read({ FIRE, -1 }))

    status_bar_icons.find_icon(OTHER_EFFECT_ID, OTHER_EFFECT_TYPE, read_parameters)

    assert.spy(read_parameters).was.called(0)
  end)
end)

describe("can_set_status_effect", function()
  it("returns true for a row without a status effect", function()
    assert.is_true(status_bar_icons.can_set_status_effect(0, 254))
  end)

  it("returns true for a row that has the assigned status effect", function()
    assert.is_true(status_bar_icons.can_set_status_effect(254, 254))
  end)

  it("returns false for a row with another status effect", function()
    assert.is_false(status_bar_icons.can_set_status_effect(33, 254))
  end)
end)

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

describe("assign_icons", function()
  it("pairs the icons with free status effects, highest first", function()
    local assignments = status_bar_icons.assign_icons({})

    assert.are.same({
      { icon = status_bar_icons.ICONS[1], status_effect = 254 },
      { icon = status_bar_icons.ICONS[2], status_effect = 253 },
    }, { assignments[1], assignments[2] })
  end)

  it("pairs every icon of ICONS", function()
    local assignments = status_bar_icons.assign_icons({})

    assert.are.equal(#status_bar_icons.ICONS, #assignments)
  end)

  it("skips used status effects", function()
    local assignments = status_bar_icons.assign_icons({ [253] = true })

    assert.are.same({
      { icon = status_bar_icons.ICONS[1], status_effect = 254 },
      { icon = status_bar_icons.ICONS[2], status_effect = 252 },
    }, { assignments[1], assignments[2] })
  end)
end)

describe("plan_status_effects", function()
  -- The planner matches icons by identity, so these needn't be entries of ICONS.
  ---@type EffectIdStatusBarIcon
  local focus_icon = { kind = "effect_id", icon_tag = "UI.Skill.Command.Icon.Skill", effect_id = FOCUS_EFFECT_ID }
  ---@type ElementStatusBarIcon
  local fire_icon = { kind = "element", icon_tag = "UI.Skill.Action.Icon.Fire", element = FIRE }
  local FOCUS_STATUS_EFFECT = 254
  local FIRE_STATUS_EFFECT = 253
  local OWN_STATUS_EFFECT = 33
  ---@type StatusBarIconAssignment[]
  local assignments = {
    { icon = focus_icon, status_effect = FOCUS_STATUS_EFFECT },
    { icon = fire_icon, status_effect = FIRE_STATUS_EFFECT },
  }

  ---@param row_name string
  ---@param status_effect integer
  ---@param icon AnyStatusBarIcon
  ---@return StatusBarEffectRow
  local function effect_row(row_name, status_effect, icon)
    return { row_name = row_name, effect_id = 1, status_effect = status_effect, icon = icon }
  end

  it("writes the assigned status effect on a row without a status effect", function()
    local plan = status_bar_icons.plan_status_effects({ effect_row("Focus", 0, focus_icon) }, assignments)

    assert.are.same({ { row_name = "Focus", status_effect = FOCUS_STATUS_EFFECT } }, plan.row_writes)
  end)

  it("matches the icon of a row without a status effect", function()
    local plan = status_bar_icons.plan_status_effects({ effect_row("Focus", 0, focus_icon) }, assignments)

    assert.are.same({ focus_icon }, plan.matched_icons)
  end)

  it("writes the assigned status effect on a row that already has it", function()
    local plan =
      status_bar_icons.plan_status_effects({ effect_row("Focus", FOCUS_STATUS_EFFECT, focus_icon) }, assignments)

    assert.are.same({ { row_name = "Focus", status_effect = FOCUS_STATUS_EFFECT } }, plan.row_writes)
  end)

  it("matches the icon of a row that already has the assigned status effect", function()
    local plan =
      status_bar_icons.plan_status_effects({ effect_row("Focus", FOCUS_STATUS_EFFECT, focus_icon) }, assignments)

    assert.are.same({ focus_icon }, plan.matched_icons)
  end)

  it("keeps a row with another status effect instead of writing it", function()
    local row = effect_row("Focus", OWN_STATUS_EFFECT, focus_icon)

    local plan = status_bar_icons.plan_status_effects({ row }, assignments)

    assert.are.same(
      { row_writes = {}, kept_rows = { row } },
      { row_writes = plan.row_writes, kept_rows = plan.kept_rows }
    )
  end)

  it("doesn't match the icon of a row that keeps its status effect", function()
    local plan =
      status_bar_icons.plan_status_effects({ effect_row("Focus", OWN_STATUS_EFFECT, focus_icon) }, assignments)

    assert.are.same({ focus_icon, fire_icon }, plan.unmatched_icons)
  end)

  it("lists an icon without a row as unmatched", function()
    local plan = status_bar_icons.plan_status_effects({ effect_row("Focus", 0, focus_icon) }, assignments)

    assert.are.same({ fire_icon }, plan.unmatched_icons)
  end)

  it("leaves a row whose icon has no assignment alone", function()
    local plan = status_bar_icons.plan_status_effects(
      { effect_row("Fire", OWN_STATUS_EFFECT, fire_icon) },
      { { icon = focus_icon, status_effect = FOCUS_STATUS_EFFECT } }
    )

    assert.are.same({ row_writes = {}, kept_rows = {}, matched_icons = {}, unmatched_icons = { focus_icon } }, plan)
  end)

  it("writes every row of one element icon", function()
    local plan = status_bar_icons.plan_status_effects(
      { effect_row("Fire1", 0, fire_icon), effect_row("Fire2", 0, fire_icon) },
      assignments
    )

    assert.are.same({
      { row_name = "Fire1", status_effect = FIRE_STATUS_EFFECT },
      { row_name = "Fire2", status_effect = FIRE_STATUS_EFFECT },
    }, plan.row_writes)
  end)

  it("matches an icon of several rows once", function()
    local plan = status_bar_icons.plan_status_effects(
      { effect_row("Fire1", 0, fire_icon), effect_row("Fire2", 0, fire_icon) },
      assignments
    )

    assert.are.same({ fire_icon }, plan.matched_icons)
  end)

  it("matches an icon that one row keeps and another takes", function()
    local plan = status_bar_icons.plan_status_effects(
      { effect_row("Fire1", OWN_STATUS_EFFECT, fire_icon), effect_row("Fire2", 0, fire_icon) },
      assignments
    )

    assert.are.same({ fire_icon }, plan.matched_icons)
  end)
end)
