# CLAUDE.md — Better Effect Icons

Three parts: **General** applies to any project, **Lua** to any Lua project, **Project** to this one only; where it
overrides a General or Lua rule, it wins. General and Lua are the shared files imported below. Instructions never go in
HTML comments; they're stripped before this file is loaded.

@.claude/shared/general.md

@.claude/shared/lua.md

# Project

A UE4SS Lua mod for Final Fantasy Resonance (Steam, Unreal Engine 5.6). The game shows one generic icon for every
ability that gives a buff or a debuff; the mod shows the icon of the status effect the ability applies instead. It also
shows the status icon of Defend on a defending unit, which the game hides. It changes no game file: everything happens
in memory while the game runs.

The mod's title is **Better Effect Icons**, its name (the mod folder) `BetterEffectIcons`. The repository is a private
GitHub repository, `Sephiroth018/ffr-better-effect-icons`, and has no GitHub Project: "Help manage the GitHub Project"
doesn't apply.

## Structure

- **`BetterEffectIcons/` is the mod folder**, as UE4SS loads it from its `Mods` folder: `enabled.txt` (its presence
  enables the mod) and the modules in `Scripts/`:
  - `main.lua`, the entry file UE4SS runs: applies the status bar, then lists the skills once and hands them to the
    skill icons and the resist indication, on the game thread at the mod's start and after every map load; and
    registers the resist indication.
  - `resist_prediction_widgets.lua` registers the resist indication's hook, reads the enemy's Reflect and resistances
    and draws the indication, and shows the party members' Reflect in widgets it creates (see "How the mod shows a
    resist indication"). It calls UE4SS.
  - `resist_prediction.lua` holds the pure rules for which skills Reflect bounces, which indication an enemy shows,
    over the game's own or where the game shows nothing, and which party members show Reflect.
  - `skill_icon_tables.lua` reads and writes the game's tables (see "How the mod changes an icon"). It calls UE4SS.
  - `skill_tables.lua` reads the skill and skill effect tables and lists every skill with its row, its id, whether it
    deals damage, whether Reflect bounces it, by `resist_prediction`'s rule, and the status effects it applies, by
    `skill_status_effects`'s rule. It calls UE4SS.
  - `skill_status_effects.lua` holds the pure rule for which status effects a skill applies, in order, and the status
    effect that means none.
  - `status_bar_tables.lua` reads and writes the status bar's data (see "How the mod shows a status icon on the status
    bar"). It calls UE4SS.
  - `status_bar_icons.lua` holds the list of the icons the mod adds to the status bar, finds the icon an effect row
    gets and assigns the icons free status effects.
  - `skill_icon_tag.lua` holds the pure rules for which of a skill's status effects have an icon tag and which icon
    tag a skill gets.
  - `property_number.lua` checks that a number read from a game property is an integer, for the table modules.
  - `copied_row_name.lua` builds the names of the rows the mod copies into the game's tables (`BetterEffectIcons_<tag>`)
    and tells whether a row name is one of them.
  - `game_objects.lua` finds the game's tables, data assets, status effect enum, the prediction appearance's class and
    the widget library's default object by their paths, each cast to its type, and logs one that isn't loaded. It
    calls UE4SS.
  - `mod_log.lua` writes a line with the mod's name to UE4SS's log.
- **Everything else is repository-only:** `CLAUDE.md`, the README and LICENSE, the tools' configuration,
  `tools/` (development scripts and the development tools), `spec/` (busted specs), `types/` (type definitions for
  `emmylua_check`) and `.github/`.
- **`tools/dev-tools/` holds the development tools**, a second UE4SS mod laid out like the mod (`enabled.txt`,
  `Scripts/`) and loaded as `BetterEffectIconsDevTools`. UE4SS runs each mod in a Lua state of its own, so the
  development tools share no state with the mod. Their modules:
  - `main.lua`, the entry file: puts the `BetterEffectIcons/Scripts/` folder next to its own in `Mods` on the module
    path, before it requires the other modules, which read the mod's; and binds the keys.
  - `resist_probe.lua`, the probe: what Ctrl+F5 logs (see "Commands"). It reads the skills through the mod's
    `skill_tables`.
  - `self_check.lua`, the self-check: what Ctrl+F6 checks and logs (see "Commands").
  - `undefined_status_effects.lua` collects the status effects `eUnitStatusCondition` doesn't define, for both tools.
  - `dev_log.lua` writes a line with the development tools' name to UE4SS's log.

  The mod's folder comes first on the module path, so a module name of the development tools must differ from every
  module of the mod.
- **`.claude/shared/` holds the copy of the shared files** this file imports (see "Hygiene"); the language files this
  project doesn't use and `repository-setup.md` come with it.

## Commands

`ci.yml` pins the tool versions; `.emmyrc.json`'s `$schema` URL follows its EmmyLua version. StyLua and `emmylua_check`
come from their GitHub releases, on `PATH`. Lua 5.4 and LuaRocks come from lua.org and luarocks.org, and LuaRocks installs
busted and LuaCov; Lua's `bin` folder and the `bin` folder of LuaRocks' tree must be on `PATH` too.

- **Format:** `stylua .`; CI runs `stylua --check .`.
- **Static checks:** `emmylua_check --warnings-as-errors .`
- **Tests:** `busted --coverage`, from the repository root; `.busted` puts `BetterEffectIcons/Scripts/` on the module
  path, and LuaCov writes its report to `luacov.report.out`. Every module lives in `BetterEffectIcons/Scripts/`, which
  `spec/` mirrors: a module's spec is `spec/<module>_spec.lua`. busted's and luassert's types are vendored like UE4SS's
  in `types/busted/` and `types/luassert/`, from LuaCATS. A spec binds `local assert = require("luassert")`: the checker
  keeps Lua's built-in type for the global `assert` that busted replaces with that module.
- **Test in the game:** `tools/switch-game-mod.ps1 checkout` swaps an installed copy of the mod in the game's
  `ue4ss\Mods` folder for a junction to the checkout the script lies in, and links the development tools next to it;
  `installed` swaps back and unlinks them (see the script's help). A swap takes effect at the game's next start. Remove
  only a junction, never its target's contents (`(Get-Item <junction>).Delete()`). UE4SS writes what the mod and the
  development tools print to `ue4ss\UE4SS.log`.
- **Probe the enemies' resistances:** Ctrl+F5 in battle logs, for each enemy's prediction widget
  (`WBP_BtlSkillResistPredict_C`), the enemy's name, whether it's analysed, the focused skill's id, whether the skill
  deals damage, and the enemy's resistance to each of the skill's status effects. It leaves out the status effects
  `eUnitStatusCondition` doesn't define. They include the ones the mod assigns to its status bar icons, which the probe
  can't read from the mod's Lua state. Then it logs the focused skill (`FocusSkillId` of the battle's view model) with its
  `skillAttrType`, `isReflectPenetration`, `TargetType` and whether it deals damage; and for each unit's layout
  (`WBP_Btl_UnitUILayout_C`), party members included, the unit's name, its relation, whether it has Reflect (status
  effect 32), its `TargetSelectState`, and the class names of the layout's entries, of its canvas's children and of the
  unit's continuing effects. Enum values are logged as numbers.
- **Self-check the mod's changes:** Ctrl+F6, after a map load, logs `PASS <check>` or
  `FAIL <check>: <count> — <up to 5 examples>` for each check, then `self-check: N passed, M failed`. The checks: every
  skill's `SkillIcon` has a `CDT_SkillIcon` row; no skill would still get a status effect's icon; every game row of
  `DT_UnitStatusConditionBrush` has its cropped copy in `CDT_SkillIcon`; Defend's display entry has `bIsDisplay` set
  and its icon's image size is 43; and each added status bar icon has effect rows, a status effect of its own that
  shows its tag, and its resized row in `DT_UnitStatusConditionBrush`. The assigned status effects are recovered from
  the effect rows, among the ones the enum doesn't define. A game object that isn't loaded fails the checks that read it.

## Game and runtime constraints

- **The game is `FFRS`**: its executable is `FFRS\Binaries\Win64\FFRS-Win64-Shipping.exe` in the install folder, and
  UE4SS sits next to it in `ue4ss\`. The environment variable `FFR_GAME_FOLDER` names the install folder; if it isn't
  set, ask the user.
- **UE4SS is the experimental 3.0.1 build**, with the engine version overridden to 5.6 in `UE4SS-settings.ini`. Its Lua
  is 5.4, which `.emmyrc.json` names.
- **UE4SS's Lua API is typed by UE4SS's own `Types.lua`**, vendored in `types/ue4ss/` from `RE-UE4SS`'s `main` branch;
  `SOURCE.md` next to it names the commit and how to update it. What it lacks or gets wrong is declared in
  `types/ue4ss_additions.lua`: `RegisterLoadMapPostHook`, and `FName:ToString` and `FText:ToString`, which `Types.lua`
  loses to the global functions `FName` and `FText`.
- **The game's types are hand-written in `types/game.lua`**, only the members the mod and the development tools use,
  each named after the game's type. `GameDataTable<T>` types a DataTable's rows, which UE4SS types as an undeclared
  `UScriptStruct`. The known casts: `StaticFindObject`'s `UObject` to the table, data asset, enum (`UEnum`), class
  (`UClass`) or default object the path names, `FindAllOf`'s `UObject` to the class it names, a `TArray` element's or
  `TMap` value's `get()` to its struct or object (a canvas's `Slots` element to `UCanvasPanelSlot`), a hook's context
  to the `RemoteUnrealParam` UE4SS passes, the prediction appearance's outer's outer to the prediction widget, a canvas
  child to the class its name was checked against, and the widget library's `Create` to the class it's given.
- **Game files are never copied into this repository**, and neither are other mods' files.

## How the mod changes an icon

Confirmed in the running game.

- **A skill's icon is a gameplay tag:** `SkillIcon` of its `FSKILL_DATA` row in `DT_SkillData`. Every skill entry draws
  it with a brush that looks the tag up in the composite table `CDT_SkillIcon` (rows `FGameplayTagBrush`: `Tag` and
  `Brush`), and the game reads the tag from the table whenever it fills an entry. The generic icons are
  `UI.Skill.Action.Icon.Support` (buff) and `UI.Skill.Action.Icon.BadStatus` (debuff). The game's skill icon textures
  are rounded squares that fill most of the texture.
- **Status effect icons** are the rows of `DT_UnitStatusConditionBrush` (also `FGameplayTagBrush`, tags
  `UI.Unit.Condition.<name>`). Their textures (`ICON_BST_<name>`) are complete icons: a pentagon badge with its own
  border and gradient that spans about half the texture, in wide transparent padding. The data asset
  `DA_UI_StatusCondition` maps a status effect (`eUnitStatusCondition`) to its tag with `GetStatusConditionProperty`; a
  status effect without an icon reads `None`.
- **A skill's status effects:** its own `statusCondition`, then those of the `DT_SkillEffectData` rows its
  `effectBundleList` names by `effectId` (-1 is an unused slot, status effect 0 is none).
- **The mod** copies the status effect rows into `CDT_SkillIcon` as `BetterEffectIcons_<tag>`, crops 10% off each
  edge of a copy's texture (`Brush.UVRegion`) so the badge shows at about the size of the game's skill icons, and sets
  `SkillIcon` of every skill with a generic icon to the tag of its first status effect that has one. Attack, element
  and heal icons stay. Applying holds no state of its own and can run any number of times: a changed skill no longer
  has a generic icon, and rows are copied (and cropped) only when missing.
- **Two skips keep the status bar's added icons out of the skill icons:** a skill's status effects leave out the
  status effects assigned to them, and the mod's own rows in `DT_UnitStatusConditionBrush` (copied row names) aren't
  copied back.

## How the mod shows a status icon on the status bar

Confirmed in the running game.

- **The status bar** (`WBP_UnitStatusConditionList`, the icons above a unit's HP) shows one icon per status effect,
  with its remaining turns, when `GetStatusConditionProperty` of `DA_UI_StatusCondition` says to display it; the icon
  is the `DT_UnitStatusConditionBrush` row with its tag. An entry in the data asset's `OverrideConditionPropertyMap`
  overrides the display with `bIsDisplay` when `bOverrideDisplay` is set.
- **The icons the mod shows** fill their 64 by 64 texture, while the status badges fill about half of theirs. The mod
  sets the image size of an icon's row to 43, so it shows at about the badges' size. This runs before the skill icons,
  so that the skill icons skip the assigned status effects from the first apply on; the copy of Defend's row that the
  skill icons make on the first apply carries the resized image size.
- **Defend** is the first case: its status effect `Deffence` (36) has an entry (tag `UI.Unit.Condition.Guard`, the
  Defend command's round shield) that the game hides with `bIsDisplay` false; the mod sets it. The setting isn't per
  side: a defending enemy shows the icon too.
- **Added icons** are for effects that apply no status effect: Focus (effect 12907) shows the Skill command's icon
  (`UI.Skill.Command.Icon.Skill`), Focus Magic (effect 15060) the Passive command's (`UI.Skill.Command.Icon.Passive`).
  Each gets a status effect value the game doesn't define, which the status bar shows with the game's turn count and
  which changes neither the buff's duration nor its effect. The mod sets the effect row's `statusCondition` to it, adds
  a display entry for it to `OverrideConditionPropertyMap`, and copies the icon's `CDT_SkillIcon` row into
  `DT_UnitStatusConditionBrush` under its copied row name. An effect row that already has another status effect keeps
  it and is logged: the game or another mod relies on it.
- **Element icons** work the same way, one per element (`eElement` 1 to 8), with the attack element icons
  (`UI.Skill.Action.Icon.Fire` and so on). An element's icon belongs to every effect row that adds the element to the
  unit's attacks, chosen by a rule so that rows a game update or another mod adds are covered: `EffectType`
  `AddElement` (17) or `AddElementWhenNoneElement` (66), the element as first `ParamList` entry and -1 as second. A
  second entry other than -1 is the one skill the effect is limited to; such a row describes that skill and gets no
  icon. Several elements can be active together and all apply; one status effect per element means a permanent
  enhancement hides the turn count of a timed one of the same element.
- **The values are assigned at run time,** on the first apply of a game session that finds every object loaded: free
  values from 254 downward (255 is left out in case the game treats it as invalid), avoiding the values of the enum
  `eUnitStatusCondition`, the data asset's map and every effect and skill row, other mods' included. Unused values such
  as 37 and 59 aren't borrowed: the game's Dispel and turn-extension rules name them.
- **The assignment is module-level state of `status_bar_tables`,** kept for the game session and reused by later
  applies; an exception to "No mutable module-level state". Recovering it from the data asset on every apply would be
  more logic for the same result: once applied, the mod's own values read as in use.

## How the mod shows a resist indication

Confirmed in the running game.

- **The game's indication** ("Weak", "Resisted", "Immune" and so on over an enemy, for elements) is the widget
  `WBP_BtlSkillResistPredict` in each enemy's `WBP_Btl_EnemyUI`, with the view model `VM_BtlSkillResistPredict`
  (`UCPP_VM_BtlSkillResistPredict`). It follows the focused skill (`SkillId`, -1 while none is focused; commands have
  ids that aren't in `DT_SkillData`). Its looks are the entries of `DA_BtlSkillResistPredict`'s `TypePropertyMap`, by
  `eResistance`: 2 `Halved` "Resisted", 3 `Invalid` "Immune", 5 `Reflect` the REFLECT logo, which the game itself
  never shows.
- **The mod's Reflect** is for a reflectable skill on an enemy with Reflect (`BtlUnitParam:HasStatusCondition(32)`),
  analysed or not: Reflect shows on its status bar. A skill is reflectable when its `skillAttrType` is `Magic` (4) and
  its `isReflectPenetration` is false; abilities (3) and items (6) aren't reflected. Reflect replaces the game's own
  indication ("Weak" and so on): a reflected spell never hits the enemy. A `ReflectPenetration` buff on the caster
  (effect type 62) is ignored, a known gap: it couldn't be tested, and the mod shows Reflect for a spell that then goes
  through.
- **The mod's other indications** are for skills that deal no damage (`damageCalcType` 0) on an analysed enemy
  (`TargetUnitParamVM.bIsAnalyzed`): "Immune" when the enemy's resistance to every status effect of the skill is 100,
  "Resisted" when one is above 0. The resistance is `GetResistanceToStatusCondition` of the unit's `BtlUnitParam`, a
  percentage. A skill's status effects are the ones the skill icons use, the status bar's assigned ones left out.
- **The trigger** is a hook on the appearance widget's `SetProperty`
  (`WBP_BtlSkillResistPredictAppearance_C:SetProperty`), which the game calls on every change of the focused skill. The
  widget class loads only with a battle, which doesn't start with a map load, so the mod registers the hook once, on
  the game thread, when `NotifyOnNewObject` reports the first view model (`/Script/mucha.CPP_VM_BtlSkillResistPredict`).
  `appearance:GetOuter():GetOuter()` is the prediction widget.
- **The draw** runs on the next tick (`ExecuteInGameThread`), after the game's own call has set the view model, and
  only when the game shows nothing (`bDisplay` false), Reflect excepted: it writes the data asset's entry to
  `PredictProperty`, sets `bDisplay` and announces both with `K2_BroadcastFieldValueChanged`. The game's bindings draw
  it and hide it at the next focus change. Calling the widget's `SetDisplay` or `SetProperty` instead draws nothing and
  calls the hook again on every tick.
- **Over the game's indication** (`bDisplay` true) the mod writes and announces only `PredictProperty`, and only when
  the view model doesn't show the entry yet, compared by the address of `PredictProperty.Texture`. The comparison ends
  the redraw: the announcement makes the game call `SetProperty`, and so the hook, again.
- **The party members' Reflect** shows the REFLECT logo over every party member (`GetRelation()` 1, `Friendlies`)
  with Reflect while the battle's focused skill (`CPP_VM_Battle.FocusSkillId` of the unit's `WBP_Btl_UnitUILayout_C`)
  is reflectable, wherever the target cursor is. A party member's layout has no prediction widget, so the mod creates
  the game's appearance widget (`WBP_BtlSkillResistPredictAppearance_C`) the first time one has to show: `Create` of
  `/Script/UMG.Default__WidgetBlueprintLibrary` with the layout as world context and no owning player, added to the
  layout's `Canvas_Layout` with `AddChildToCanvas`, with the `LayoutData`, `bAutoSize` and `ZOrder` of the break
  logo's slot (`WBP_Btl_Logo_Break_C`) in the same canvas, and the REFLECT looks set once with its `SetProperty`.
  After that only its visibility changes: `HitTestInvisible` (3), so it never takes a click meant for the unit, or
  `Collapsed` (1). The update runs on the hook's tick after the enemy's draw, for every layout from `FindAllOf`;
  layouts without a unit (an earlier battle's) are skipped.
- **The mod's widget is found again in the canvas,** not kept: it's the canvas's direct child (`Slots`, each slot's
  `Content`) of the appearance class, which a party member's canvas has no other of (an enemy's is nested in its
  `WBP_Btl_EnemyUI_C`). Its `SetProperty` fires the hook too; the hook skips an appearance whose outer's outer isn't a
  `WBP_BtlSkillResistPredict_C`.
- **Two pieces of module-level state of `resist_prediction_widgets`,** exceptions to "No mutable module-level state":
  whether the hook is registered, since `RegisterHook` adds a second hook on a second call; and the skills by id from
  the last apply, since reading the skill table on every focus change would be too slow.
- **`GetResistanceToStatusCondition` includes the resistance an application builds up:** each application raises it by
  a fixed amount (20 for Blind on a Sandworm), it wears off over the following rounds, and a new battle starts from the
  table's value. An enemy without resistance shows "Resisted" after an application.

## Knowledge sources

In order of authority:

1. **The running game**, through UE4SS's dumps and Live View: classes, properties, DataTable rows and widget trees as
   they are in memory.
2. **The game's packaged files**, read with a tool such as FModel, for assets that aren't loaded.
3. **The UE4SS documentation** (docs.ue4ss.com) for its Lua API.
4. **Other mods' source and community answers** are hints only, confirmed in the game before relying on them.

## Verification

CI runs the Definition of done's steps 2, 4 and 5 (`stylua --check`, `busted --coverage` and `emmylua_check`). Logic
that doesn't call UE4SS's API is tested with busted. Modules that call UE4SS's API can't run outside the game: `.luacov`
excludes them by name (`main.lua`, `game_objects.lua`, `resist_prediction_widgets.lua`, `skill_icon_tables.lua`,
`skill_tables.lua` and `status_bar_tables.lua`), and the coverage threshold in `ci.yml` covers the rest. The development
tools lie outside `.luacov`'s `include`. Step 3 and everything the player sees are checks in the game by the user, on
the junction (see "Commands"), listed in the PR's description; Claude then reads `UE4SS.log` for errors from the mod.

The checklist of a PR that touches the mod asks the user for Ctrl+F6 after a map load (see "Commands"), and Claude reads
the result from `UE4SS.log`. It replaces the checks of the data the mod writes: that the skill icons and the status bar
icons are as before, and that they are still right after a map change. What the self-check can't see stays a check by
the user: how an icon looks and its size on screen, turn counts, and the resist indication in battle.

A PR that touches only `CLAUDE.md`, the README, dotfiles and dot folders has no checklist: the game loads none of them.

## Versioning

None yet, and no releases: both are decided before the first version that's given to anyone. Before the first release
or before the repository is made public, the assumption that the LuaCATS type definitions in `types/busted/` and
`types/luassert/` are under the MIT license is checked again (see their `SOURCE.md`).
