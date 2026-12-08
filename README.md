# Better Effect Icons

[![CI](https://github.com/Sephiroth018/ffr-better-effect-icons/actions/workflows/ci.yml/badge.svg)](https://github.com/Sephiroth018/ffr-better-effect-icons/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/Sephiroth018/ffr-better-effect-icons)](https://github.com/Sephiroth018/ffr-better-effect-icons/releases/latest)
[![License](https://img.shields.io/github/license/Sephiroth018/ffr-better-effect-icons)](LICENSE)

## Contents

- [Description](#description)
  - [Skill icons](#skill-icons)
  - [Status bar icons](#status-bar-icons)
    - [Defend icon](#defend-icon)
    - [Focus and Focus Magic icons](#focus-and-focus-magic-icons)
    - [Element enhancement icons](#element-enhancement-icons)
  - [Resist indications](#resist-indications)
    - [Status effect resistance](#status-effect-resistance)
    - [Reflect](#reflect)
- [Installation instructions](#installation-instructions)
  - [Requirements](#requirements)
  - [Installation](#installation)
  - [Updating](#updating)
  - [Uninstalling](#uninstalling)
- [Reporting a bug](#reporting-a-bug)
- [Shout outs](#shout-outs)
- [Building and testing](#building-and-testing)
- [AI disclaimer](#ai-disclaimer)
- [License](#license)

## Description

A [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) Lua mod for Final Fantasy Resonance. Buff and debuff abilities show the
icon of the status effect they apply instead of one generic icon. It also adds status icons for Defend, Focus, Focus
Magic and element enhancements, and shows Immune, Resisted and Reflect on targets while an ability is focused.

The mod changes the game only in memory: it changes no game file and saves nothing, so without it the game shows its own
icons again at the next start.

### Skill icons

Changes the icon of an ability that has the game's generic buff or debuff icon to the icon of the status effect it
applies, in the skill lists and the battle command list. With several status effects, the first that has an icon is
chosen, the target's before the user's or the party's.

### Status bar icons

#### Defend icon

A defending unit now shows the Defend command's shield among the status icons above its HP.

#### Focus and Focus Magic icons

A unit with Focus shows the Skill command's icon among its status icons, one with Focus Magic the Passive command's, as
the game has no icon for either.

#### Element enhancement icons

A unit whose attacks are enhanced with an element shows that element's attack icon among its status icons, whether the
enhancement comes from an item, a passive ability or a timed buff.

- A timed enhancement shows its remaining turns, a permanent one no number.
- Several elements active together each show their icon.
- Not shown: an enhancement that applies to one skill only.

### Resist indications

#### Status effect resistance

While an ability that applies status effects and deals no damage is focused in battle, enemies show how they resist
them, with the looks the game uses for elements, the only resistances it shows itself.

- "Immune": the enemy is immune to all the status effects it would get.
- "Resisted": it resists at least one of them.
- Not shown: on enemies that aren't analysed, as for elements.

#### Reflect

While a spell that Reflect bounces is focused, every unit with Reflect shows the game's REFLECT logo.

- Enemies show it in place of "Weak", "Resisted" and the like, analysed or not.
- Party members show it where the game shows a broken unit's BREAK logo.
- Not shown: for abilities, items and spells that go through Reflect.

## Installation instructions

### Requirements

[UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) 4.0.0.

### Installation

Download `BetterEffectIcons-<version>.zip` from the
[latest release](https://github.com/Sephiroth018/ffr-better-effect-icons/releases/latest) and extract it into the game's
install folder, the one that holds the `FFRS` folder (in Steam: right-click the game, Manage, Browse local files). The
zip holds the folders from there down, so the mod lands in `FFRS\Binaries\Win64\ue4ss\Mods\BetterEffectIcons`.

Load it after other mods that change skills or status effects (in UE4SS's `mods.txt`, list it below them): the icons
for Focus, Focus Magic and element enhancements use status effect values that nothing else uses at the time the mod
starts.

### Updating

Delete the `BetterEffectIcons` folder in `FFRS\Binaries\Win64\ue4ss\Mods`, then extract the new version's zip as above,
so that files the new version dropped don't linger. The [changelog](CHANGELOG.md) lists what changed.

### Uninstalling

Delete the `BetterEffectIcons` folder in `FFRS\Binaries\Win64\ue4ss\Mods`, and its line in `mods.txt` if you added one.

## Reporting a bug

Open a [bug report](https://github.com/Sephiroth018/ffr-better-effect-icons/issues/new/choose) and attach `UE4SS.log`
from `FFRS\Binaries\Win64\ue4ss` if you can.

## Shout outs

The [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) team, whose injector and Lua API the mod is built on.

## Building and testing

The `BetterEffectIcons` folder is the mod. `.github/workflows/release.yml` builds the release zip and publishes a
release on a tag `v<version>`. `gh workflow run release.yml --ref <branch>` is its dry run: it leaves the zip and the
release notes as the run's artifact `release` and publishes nothing.

`.github/workflows/ci.yml` has the tools, their versions and the commands CI runs:

- formatting with [StyLua](https://github.com/JohnnyMorganz/StyLua): `stylua --check .`
- static checks with [EmmyLua](https://github.com/EmmyLuaLs/emmylua-analyzer-rust):
  `emmylua_check --warnings-as-errors .`
- tests with [busted](https://lunarmodules.github.io/busted/) on Lua 5.4: `busted --coverage`

The code that reads and writes the game's tables runs only inside the game. To try a checkout there,
`tools/switch-game-mod.ps1 checkout` makes UE4SS load the checkout and the development tools in place of the installed
mod, next to the other installed mods, with hot reload on, from a separate `ue4ss\DevMods` folder; the regular `Mods`
folder stays as it is. With `-Isolated`, only the checkout, the development tools and UE4SS's `Keybinds` load.
`tools/switch-game-mod.ps1 installed` restores UE4SS's settings and loads the regular mods again. UE4SS writes what the mod logs to `ue4ss\UE4SS.log`.

## AI disclaimer

This project is AI-assisted: [Claude Code](https://claude.com/claude-code) does most of the implementation, under the
direction and review of the maintainer. Commits written by Claude carry a `Co-Authored-By: Claude` trailer, and
everything it posts on GitHub is marked as generated with Claude Code.

## License

[MIT](LICENSE)
