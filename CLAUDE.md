# CLAUDE.md — Better Effect Icons

Three parts: **General** applies to any project, **Lua** to any Lua project, **Project** to this one only; where it
overrides a General or Lua rule, it wins. General and Lua are the shared files imported below. Instructions never go in
HTML comments; they're stripped before this file is loaded.

@.claude/shared/general.md

@.claude/shared/lua.md

# Project

A UE4SS Lua mod for Final Fantasy Resonance (Steam, Unreal Engine 5.6). The game shows one generic icon for every
ability that gives a buff or a debuff; the mod's goal is to show the icon of the effect the ability applies instead. It
changes no game file: everything happens in memory while the game runs.

The mod's title is **Better Effect Icons**, its name (the mod folder) `BetterEffectIcons`. The repository is a private
GitHub repository, `Sephiroth018/ffr-better-effect-icons`, and has no GitHub Project: "Help manage the GitHub Project"
doesn't apply.

Nothing but the skeleton exists yet. How the mod replaces an icon is an architecture decision still to be planned (see
"Working agreement"), after the open questions under "What's known about the game" are answered.

## Structure

- **`BetterEffectIcons/` is the mod folder**, as UE4SS loads it from its `Mods` folder: `Scripts/main.lua` (the entry
  file UE4SS runs) and `enabled.txt` (its presence enables the mod).
- **Everything else is repository-only:** `CLAUDE.md`, the README and LICENSE, the tools' configuration,
  `tools/` (development scripts), `spec/` (busted specs), `types/` (type definitions for `emmylua_check`) and
  `.github/`.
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
  `ue4ss\Mods` folder for a junction to the checkout the script lies in; `installed` swaps back (see the script's help).
  A swap takes effect at the game's next start. Remove only a junction, never its target's contents
  (`(Get-Item <junction>).Delete()`). UE4SS writes what the mod prints to `ue4ss\UE4SS.log`.

## Game and runtime constraints

- **The game is `FFRS`**: its executable is `FFRS\Binaries\Win64\FFRS-Win64-Shipping.exe` in the install folder, and
  UE4SS sits next to it in `ue4ss\`. The environment variable `FFR_GAME_FOLDER` names the install folder; if it isn't
  set, ask the user.
- **UE4SS is the experimental 3.0.1 build**, with the engine version overridden to 5.6 in `UE4SS-settings.ini`. Its Lua
  is 5.4, which `.emmyrc.json` names.
- **UE4SS's Lua API is typed by UE4SS's own `Types.lua`**, vendored in `types/ue4ss/` from `RE-UE4SS`'s `main` branch;
  `SOURCE.md` next to it names the commit and how to update it.
- **Game files are never copied into this repository**, and neither are other mods' files.

## What's known about the game

Found by reading the game's file index, the names in its executable and other mods' Lua. None of it is confirmed in the
running game yet.

- **A skill's icon is one of twelve categories**, the enum `ESkillIcon`: `Aid`, `Attack`, `BadStatus`, `Heal` and the
  eight elements. The DataTables `DT_SkillIcon`, `DT_CommandSkillIcon` and `DT_ActionSkillIcon` exist; that they map the
  enum to textures is inferred from their names.
- **Every status effect has its own texture**, `ICON_BST_<name>` (77 of them). `DT_UnitStatusConditionBrush` exists;
  that it maps a status effect to its icon is inferred from its name.
- **A skill's status effects are in the data:** `SKILL_DATA` rows (`DT_SkillData`) have `effectBundleList`, whose
  entries' `effectId` names a `SKILL_EFFECT_DATA` row (`DT_SkillEffectData`) with a `statusCondition`
  (`eUnitStatusCondition`), and a `statusCondition` of their own. Another mod reads them from the live DataTables with
  `FindAllOf("DataTable")` and `ForEachRow`.
- **Lua can draw a packaged texture**: another mod loads one with `StaticFindObject` or `LoadAsset` and sets it on a
  UMG `Image` with `SetBrushFromTexture`.
- **Skill icon widgets:** `WBP_SKillIconEntryLayoutPanel` is the candidate for where a skill's icon is drawn.

Open questions: which widget function sets a skill's icon and whether a hook on it can tell which skill it's for, which
screens show skill icons (battle commands, ability lists), what to show for a skill with several effects, and the row
layouts of `DT_SkillIcon` and `DT_UnitStatusConditionBrush`.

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
excludes them by name (for now the entry file `main.lua`), and the coverage threshold in `ci.yml` covers the rest. Step
3 and everything the player sees are checks in the game by the user, on the junction (see "Commands"), listed in the
PR's description; Claude then reads `UE4SS.log` for errors from the mod.

A PR that touches only `CLAUDE.md`, the README, dotfiles and dot folders has no checklist: the game loads none of them.

## Versioning

None yet, and no releases: both are decided before the first version that's given to anyone. Before the first release
or before the repository is made public, the assumption that the LuaCATS type definitions in `types/busted/` and
`types/luassert/` are under the MIT license is checked again (see their `SOURCE.md`).
