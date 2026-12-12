# CLAUDE.md — Better Effect Icons

@.claude/shared/general.md

@.claude/shared/lua.md

# Project

A UE4SS Lua mod for Final Fantasy Resonance (Steam, Unreal Engine 5.6). The game shows one generic icon for every
ability that gives a buff or a debuff; the mod shows the icon of the status effect the ability applies instead. It also
adds status icons and resist indications the game lacks; the README lists them. It changes no game file: everything
happens in memory while the game runs.

The mod's title is **Better Effect Icons**, its name (the mod folder) `BetterEffectIcons`. The repository is a private
GitHub repository, `Sephiroth018/ffr-better-effect-icons`, and has no GitHub Project: "Help manage the GitHub Project"
doesn't apply.

## Structure

- **Only `BetterEffectIcons/` ships:** the mod folder as UE4SS loads it from its `Mods` folder, with
  `Scripts/main.lua` as the entry file. Everything else is repository-only.
- **Modules that call UE4SS's API are in `Scripts/game/`,** required as `game.<module>`. They run only in the game, and
  `.luacov` excludes the folder; the other modules need no UE4SS call and are tested by busted.
- **A game module is a thin adapter:** it reads the game's objects into plain data and writes back what a pure module
  decided. It isn't a general layer over UE4SS's API: faking that in busted would encode assumptions only the game
  confirms.
- **Every apply is repeatable:** it runs at the mod's start, after a hot reload too, and after every map load, since
  the game may reload its tables.
- **`tools/dev-tools/` holds the development tools**, a second UE4SS mod, loaded as `BetterEffectIconsDevTools`. UE4SS
  runs each mod in a Lua state of its own, so they share no state with the mod. They put the mod's `Scripts/` folder
  first on their module path, so a module name of theirs must differ from every module of the mod.

## Commands

`ci.yml` pins the tool versions; `.emmyrc.json`'s `$schema` URL follows its EmmyLua version. StyLua and `emmylua_check`
come from their GitHub releases, on `PATH`. Lua 5.4 and LuaRocks come from lua.org and luarocks.org, and LuaRocks
installs busted and LuaCov; Lua's `bin` folder and the `bin` folder of LuaRocks' tree must be on `PATH` too.

- **Format:** `stylua .`; CI runs `stylua --check .`.
- **Static checks:** `emmylua_check --warnings-as-errors .`
- **Tests:** `busted --coverage`, from the repository root. A spec binds `local assert = require("luassert")`: the
  checker keeps Lua's built-in type for the global `assert` that busted replaces with that module.
- **Test in the game:** `tools/switch-game-mod.ps1 checkout` makes UE4SS load the checkout and the development tools in
  place of the installed ones, next to the other installed mods as they are enabled, with hot reload (Ctrl+R) on;
  `-Isolated` loads only the checkout, the development tools and UE4SS's `Keybinds`. It links them into
  `ue4ss\DevMods` and points `UE4SS-settings.ini` there, after backing it up as `UE4SS-settings.ini.installed`. Mods
  of `+ModsFolderPaths` folders stay unloaded. `installed` restores the ini and deletes `DevMods`. A swap takes effect
  at the game's next start. Remove only a junction, never its target's contents (`(Get-Item <junction>).Delete()`).
  UE4SS writes what the mod and the development tools print to `ue4ss\UE4SS.log`.
- **Reload the mods in a running game:** Ctrl+R, UE4SS's default hot reload key, where R does nothing in the game; it
  picks up changed Lua files of the linked folders.
- **Test a conflict with another mod:** install it and run `checkout`; one that isn't installed can be copied into
  `ue4ss\DevMods` after `checkout`, and is deleted at the next swap.
- **The development tools' panel:** Ctrl+F5 shows or hides it, Esc closes it, W and S move the highlight, F runs the
  highlighted row; the panel's status line names the run, and `UE4SS.log` gets the row's output between the markers
  `===== run <n>: <row>, start =====` and `..., end =====`, or `..., failed =====` after a failed run's error. `<n>` is
  the status line's run number.
- **Self-check the mod's changes:** the row "Self-check" after a map load logs PASS or FAIL for each check of the data
  the mod writes (`self_check` of the development tools).
- **Probe the tooltips and a battle:** the row "Tooltip probe" logs the skill tooltips on screen, in the menus too, and
  hooks their fill (`tooltip_probe`); the hooks log on later fills, outside the run's markers. The row "Battle probe"
  logs, in battle, the focused skill with its effect rows and the effect rows their parameters name, each enemy's
  resistances to its status effects, and every unit's layout and continuing effects with their turns left
  (`resist_probe` of the development tools). The hooked paths are module-level state of `tooltip_probe`, an exception
  to "No mutable module-level state": `RegisterHook` adds a second hook on a second call.
- **Census of skill effect targets and sources:** after a map load, the row "Skill icon census" lists the skills whose
  icon is a status effect icon (`skill_icon_census`), "Skill effect census" logs who the skills' status effects target
  (`skill_effect_census`), and "Skill source census" which data sources name the skills, and so whether the player,
  enemies or both use them (`skill_source_census` of the development tools).
- **Dry run of a release:** `gh workflow run release.yml --ref <branch>` builds the release zip and the notes from the
  branch, as the run's artifact `release`, and publishes nothing; `gh run download <run id> --name release` fetches it.
  A ready PR that changes `release.yml` runs it too.

## Game and runtime constraints

- **The game is `FFRS`**: its executable is `FFRS\Binaries\Win64\FFRS-Win64-Shipping.exe` in the install folder, and
  UE4SS sits next to it in `ue4ss\`. The environment variable `FFR_GAME_FOLDER` names the install folder; if it isn't
  set, ask the user.
- **UE4SS is 4.0.0**, with no engine version override in `UE4SS-settings.ini`: its scan's first attempt logs
  `Failed to find EngineVersion`, and the second finds 5.6, as expected.
- **UE4SS's Lua API is typed by UE4SS's own `Types.lua`**, vendored in `types/ue4ss/`; `SOURCE.md` next to it names
  the commit and how to update it. What it lacks or gets wrong is declared in `types/ue4ss_additions.lua`.
- **Only a class's properties can be listed from Lua**, with each super class walked on its own. A dead end, from
  UE4SS's source and the game: `UDataTable:GetRowStruct` returns a plain object, and `StaticFindObject` or
  `StructProperty:GetStruct` on a script struct return a struct value; none has `ForEachProperty`.
- **A DataTable's `RowStruct` reads from Lua,** named without the C++ prefix `F` (`SKILL_DATA`).
- **The game's types are hand-written in `types/game.lua`.** The known casts: `StaticFindObject`'s `UObject` to the
  table, data asset, enum (`UEnum`), class (`UClass`) or default object the path names, `FindAllOf`'s and
  `FindFirstOf`'s `UObject` to the class they name, `StaticConstructObject`'s `UObject` to the class it's given, a
  `TArray` element's or `TMap` value's `get()` to its struct or object (a canvas's `Slots` element to
  `UCanvasPanelSlot`), a hook's context to the `RemoteUnrealParam` UE4SS passes, the prediction appearance's outer's
  outer to the prediction widget, a canvas child to the class its name was checked against, a widget to the class `IsA`
  checked, a widget tree's outer to its user widget, the widget library's `Create` to the class it's given, a
  `UDataTable` to the `GameDataTable` of the row struct its `RowStruct` names or a field types it with, and
  `UEnum:GetNameByValue`'s result, which the vendored definitions leave out, to `FName`.
- **Game files are never copied into this repository**, and neither are other mods' files.

## Skill icons

Confirmed in the running game.

- A skill's icon is a gameplay tag: `SkillIcon` of its `FSKILL_DATA` row in `DT_SkillData`.
- Every skill entry draws it with a brush that looks the tag up in the composite table `CDT_SkillIcon` only, so the mod
  copies the status effect icons' rows there.
- The game reads the tag from the table whenever it fills an entry: a changed row shows without a refresh.
- Status effect icons are the rows of `DT_UnitStatusConditionBrush` (tags `UI.Unit.Condition.<name>`).
- A status effect icon's texture (`ICON_BST_<name>`) is a badge that spans about half the texture, in transparent
  padding; a skill icon fills most of its texture. Hence the crop of the copies.
- The data asset `DA_UI_StatusCondition` maps a status effect (`eUnitStatusCondition`) to its tag with
  `GetStatusConditionProperty`; a status effect without an icon reads `None`.
- A skill's status effects are its own `statusCondition`, then those of the `DT_SkillEffectData` rows its
  `effectBundleList` names by `effectId` (-1 is an unused slot, status effect 0 is none).
- A bundle entry names its effect's target with `TargetType` (`eSkillTargetType`): almost all status effect entries go
  to the skill's target (`SkillTarget`), the rest to the caster (`Self`) or a group (`Group`).
- An entry's `targetRelation` (`eRelation`) reads `Friendlies` on the entries that debuff the skill's target too; only
  `Group` entries use both values. Assumed from the rows: the relation qualifies a `Group` only.
- Some skills apply status effects both to the caster or its group and to the skill's target, Whiteout (300300) among
  them; the caster's are mostly buffs, but can be debuffs (Slow, Confusion). No skill with a `statusCondition` of its
  own has entries with a status effect.
- The skills with a `statusCondition` of their own (Gravity, Graviga, Gravija) have no effect row for it, so no
  duration or application chance is known for them.

## Skill sources

Confirmed in the running game with `skill_source_census`, except where marked.

- No `FSKILL_DATA` field says who uses a skill; only the rows of other tables that name its id do.
- `DT_BtlUnitAIParameter` holds the AI's skills of `Enemy`, `Boss`, `Vision` and `Beast` units, never of `Playable`
  ones; a row's `ID` is its unit's.
- The AI rows of Vision and Beast units give no side (from the user): beasts and summons can't be controlled, so the
  player sees no skill entry of theirs, and a Vision's AI names resonance skills such as Towering Rampart.
- Not loaded after a map load: the tables of `SKILL_FEED_ITEM_DATA`, `SKILL_MIX_ITEM_DATA`,
  `MAGIC_SWORD_DETAIL_DATA` and `SKILL_FIGHT_DATA`.

## Status bar

Confirmed in the running game, except the assumption about 255.

- The status bar (`WBP_UnitStatusConditionList`, the icons above a unit's HP) shows one icon per status effect, with
  its remaining turns, when `GetStatusConditionProperty` of `DA_UI_StatusCondition` says to display it; the icon is the
  `DT_UnitStatusConditionBrush` row with its tag.
- An entry in the data asset's `OverrideConditionPropertyMap` overrides the display with `bIsDisplay` when
  `bOverrideDisplay` is set.
- Defend's status effect `Deffence` (36) has an entry that the game hides with `bIsDisplay` false. The setting isn't
  per side: a defending enemy shows the icon too.
- A status effect value the game doesn't define shows on the status bar with the game's turn count, and changes
  neither the buff's duration nor its effect. The icons for effects that apply no status effect use such values; their
  entries set `bOverrideDisplay` all the same, so that they don't rely on the game's default.
- The values are assigned at run time, so that they avoid the ones another mod uses. 255 is left out on the assumption
  that the game may treat it as invalid.
- Unused values of the enum, such as 37 and 59, aren't borrowed: the game's Dispel and turn-extension rules name them.
- Element enhancements are found by a rule, not a list of rows, so that rows a game update or another mod adds are
  covered.
- Several elements can be active together and all apply. One status effect per element means a permanent enhancement
  hides the turn count of a timed one of the same element.
- The status bar is applied before the skill icons, so the skill icons' copy of Defend's row carries the status bar's
  image size.
- The assignment is module-level state of `status_bar_tables`, kept for the game session; an exception to "No mutable
  module-level state". The first assignment of a Lua state takes the status effects of the data asset's entries with an
  icon's tag, which a hot reload leaves behind, except the enum's values: another entry with such a tag would make the
  mod write a real status effect to the effect rows. Reading them on every apply would break the icons if the game reloaded
  the data asset but not the effect rows; recovering from the effect rows can't tell the mod's values from another's.
- An icon removed from the mod's list leaves its entry in the data asset until the game restarts.

## Resist indication

Confirmed in the running game.

- The game's indication ("Weak", "Resisted", "Immune" and so on over an enemy, for elements) is the widget
  `WBP_BtlSkillResistPredict` in each enemy's `WBP_Btl_EnemyUI`, with the view model `VM_BtlSkillResistPredict`
  (`UCPP_VM_BtlSkillResistPredict`).
- It follows the focused skill (`SkillId`, -1 while none is focused; commands have ids that aren't in `DT_SkillData`).
- Its looks are the entries of `DA_BtlSkillResistPredict`'s `TypePropertyMap`, by `eResistance`: 2 `Halved`
  "Resisted", 3 `Invalid` "Immune", 5 `Reflect` the REFLECT logo, which the game itself never shows.
- Reflect (status effect 32) bounces a skill whose `skillAttrType` is `Magic` (4) and whose `isReflectPenetration` is
  false; abilities (3) and items (6) aren't reflected.
- An enemy shows Reflect analysed or not: Reflect is on its status bar anyway.
- A `ReflectPenetration` buff on the caster (effect type 62) is ignored: it couldn't be tested, and the mod shows
  Reflect for a spell that then goes through.
- The game calls the appearance widget's `SetProperty` on every change of the focused skill. The widget class loads
  only with a battle, which doesn't start with a map load, so the hook waits for the first view model. The mod's start
  tries it once too: a hot reload in a battle creates no view model.
- Calling the prediction widget's `SetDisplay` or `SetProperty` to draw an indication draws nothing and calls the hook
  again on every tick. The mod writes the view model's fields and announces them instead.
- A party member's layout (`WBP_Btl_UnitUILayout_C`) has no prediction widget, so the mod creates the game's
  appearance widget in it, in the break logo's place.
- `GetResistanceToStatusCondition` includes the resistance an application builds up: each application raises it by a
  fixed amount (20 for Blind on a Sandworm), it wears off over the following rounds, and a new battle starts from the
  table's value. An enemy without resistance shows "Resisted" after an application.
- Four pieces of module-level state of `resist_prediction_widgets`, exceptions to "No mutable module-level state":
  whether the hook is registered, since `RegisterHook` adds a second hook on a second call; the skills by id from the
  last apply, since reading the skill table on every focus change would be too slow; whether the pass over the party's
  layouts is scheduled, since every enemy's `SetProperty` calls the hook and one pass per tick is enough; and whether
  a layout without a break logo was logged, since the log would repeat on every focus change. Apart from the hook, a
  hot reload needs nothing for them: the apply at the mod's start fills the skills by id again.

## Skill tooltip

Confirmed in the running game with `tooltip_probe` and the census, except where marked.

- The skill tooltip is `WBP_Tooltip_Skill_C`, the same widget in the menus and in battle, in the content slot of the
  tooltip frame `WBP_Tooltip_C`. Its root `VerticalBox_0` holds the row with `DamagePower` and `BreakPower`, then
  `Overlay_0` with `Text_Description`.
- The game may keep a second, detached tooltip with stale text; only the one inside the frame's content slot is shown.
- The game calls `SetDescriptData(FActionKey)` on every fill. A Lua hook on it runs once the description is set.
  Hooks on `SetText` and `CPP_VM_Tooltip:SetIsDisplayTooltip` never fire.
- `Text_Description` is a `UCommonRichTextBlock` with only the text style decorator `RTBD_TextStyle_C`: no image
  decorator and no inline icon table, so it can't draw icons.
- MogHub Insight appends its line to `Text_Description`'s text, more than one tick after the game's fill, in the menus
  and in battle; the view model's `ActionData.Description` keeps the game's text.
- The tooltip isn't shown during target selection (from play), so it can't show the chance against a target.
- Of the two target types that could mean "multicastable", only `SingleAndGroup` is in use, on one skill today (from
  the census).
- `defaultTargetRelation` is the side a selection starts on. `isSameRelationTargetingDisabled` and
  `isHostilityRelationTargetingDisabled` each forbid one side; with both false the skill can target either side.
- An effect row's `addProbability` is its application chance: `activationProbability` is 100 on every row with a
  status effect.
- An effect row's `effectEndActionNum` is its duration in turns: the skill descriptions' `{Effect1Turn}` shows it. -1
  is permanent (Reraise).

## Hot reload

Confirmed in the running game.

- A hot reload (Ctrl+R, or "Restart All Mods" on UE4SS's console) throws away the mod's Lua state and runs `main.lua`
  again, while the game keeps what the mod wrote.
- UE4SS removes a reloaded mod's `RegisterHook`, `RegisterLoadMapPostHook` and `NotifyOnNewObject` callbacks: nothing
  is registered twice, and no callback calls into the old Lua state. `ModRef.OnUnload` isn't needed.
- `EnableAutoReloadingLuaMods` (`[General]` of `UE4SS-settings.ini`, read at the game's start) reloads a mod when a file
  in its `Scripts` folder is saved, through the junction too: only that mod, not all of them as Ctrl+R does.
- A `main.lua` with a syntax error leaves the mod stopped, without its hooks, until the next good save.
- `tools/switch-game-mod.ps1 checkout` leaves the option off: it reloads on every save, half-finished edits included,
  and a failed load stops the mod mid-battle. Ctrl+R reloads when asked.

## Development tools' panel

Confirmed in the running game.

- A panel can be built from Lua: `UWidgetBlueprintLibrary:Create` of the class `/Script/UMG.UserWidget`, then a
  `WidgetTree` and its widgets made with `StaticConstructObject` and assigned to the user widget's `WidgetTree`.
- `UUserWidget:SetIsFocusable` can't be called from UE4SS (it reads as a `TrivialObject`); the property
  `bIsFocusable` can be set.
- The game hides the Windows mouse cursor: `bShowMouseCursor` and `SetInputMode_UIOnlyEx` don't bring it back, so the
  panel can't be aimed at with the mouse. Hence W, S and F, the game's own keys for up, down and confirm.
- While the panel holds the input with `SetInputMode_UIOnlyEx`, W, S, F and Esc don't reach the game; UE4SS's key binds
  fire all the same.
- The three pieces of the panel's module-level state are exceptions to "No mutable module-level state": the open panel,
  since the key binds that close it and move its highlight have only that to find it by; the highlighted row, so that
  the panel opens on the row last chosen; and the count of runs, so that each run changes the status line.
- Assumed, since the panel takes every key and the player can't cause a map load while it's open: a map load removes
  the panel from the viewport and leaves the input mode the panel's, until a key of the panel closes what's left.
- A deliberate limitation, assumed from the code: a hot reload while the panel is open leaves the old panel on screen,
  without its key binds, until the next map load; Ctrl+F5 twice gives the input back. Close the panel before a reload.

## Knowledge sources

In order of authority:

1. **The running game**, through UE4SS's dumps and Live View: classes, properties, DataTable rows and widget trees as
   they are in memory.
2. **The game's packaged files**, read with a tool such as FModel, for assets that aren't loaded.
3. **The UE4SS documentation** (docs.ue4ss.com) for its Lua API.
4. **Other mods' source and community answers** are hints only, confirmed in the game before relying on them.

## Verification

CI runs the Definition of done's steps 2-5 (`stylua --check`, `busted --coverage` and `emmylua_check`). The coverage
threshold in `ci.yml` covers the modules `.luacov` doesn't exclude; the excluded ones and the development tools run only
in the game. That the mod loads in the game and everything the player sees are checks in the game by the user, on the
junction (see "Commands"), listed in the PR's description; Claude then reads `UE4SS.log` for errors from the mod.

The checklist of a PR that touches the mod asks for the self-check row after a map load (see "Commands"); Claude reads
the result from `UE4SS.log`. It replaces the checks that the skill and status bar icons are as before, also after a map
change. How an icon looks on screen, turn counts and the resist indication stay checks by the user.

A PR that touches only `CLAUDE.md`, the README, `CHANGELOG.md`, dotfiles and dot folders has no checklist: the game loads
none of them.

## Versioning

- **SemVer, from `1.0.0`:** patch is a fix, minor a new icon or indication, major a change that needs more from the
  player than replacing the files. A raised UE4SS requirement is a minor all the same: the mod's own files
  are only replaced.
- **`mod_version` holds the last released version**, the one place in the tree; the mod logs it at its start, so a bug
  report can name it from `UE4SS.log`.
- **A release is a deliberate act:** a release PR sets `mod_version` and renames the changelog's "Unreleased" heading to
  the version; then a tag `v<version>` is pushed on its merge commit, only on the user's go-ahead.
- **The tag publishes the GitHub Release** (`release.yml`): titled with the version, the version's changelog lines as
  notes, and `BetterEffectIcons-<version>.zip`. The run fails unless the tag is `v` plus `mod_version`, the changelog's
  top heading is the version and the tagged commit is on `main`. Nexus Mods gets the same zip and lines by hand.
- **The zip mirrors the game's install folder,** `FFRS/Binaries/Win64/ue4ss/Mods/BetterEffectIcons/`, so that a part
  outside `Mods` can join it. The mod folder holds copies of `README.md`, `CHANGELOG.md` and `LICENSE` too: at the
  zip's root they would land in the game's root, among other mods' files.
- **`CHANGELOG.md` is for players and is pasted to Nexus Mods,** so it has no dates (the tag has them), no issue numbers
  and no subheadings: a `## <version>` heading per version, newest on top, below `## Unreleased` while there are
  unreleased entries.
- **One line per change the player sees, in telegraph style:** a noun phrase without a trailing period, nothing on how
  or why, starting with its kind, `Added:`, `Changed:`, `Fixed:` or `Removed:`, in that order within a version
  (`- Fixed: Focus icon missing after a map change`). On Nexus Mods the lines are pasted without the leading `- `.
- **The PR that changes what the player sees adds its line under "Unreleased"**, written by Claude and reviewed with the
  PR. Repository-only changes get none.
