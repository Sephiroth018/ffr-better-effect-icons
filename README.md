# Better Effect Icons

A [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) Lua mod for Final Fantasy Resonance (Steam). The game shows one generic
icon for every ability that gives a buff or a debuff. This mod shows the icon of the status effect the ability applies
instead, the same icon the game shows on a unit that has the effect: in the skill lists and in the battle command list.

- Only abilities with the generic buff or debuff icon change; attacks, element spells and heals keep their icon.
- An ability with several status effects shows the first one that has an icon.
- Enemy abilities change too, since the game keeps them in the same table. Passive abilities don't change.

It also shows a status icon on a defending unit, the Defend command's shield with its remaining turns, among the other
status icons above the unit's HP; the game hides it. Defending enemies show it too.

Focus and Focus Magic get a status icon there as well, which the game has none for: Focus shows the Skill command's
icon, Focus Magic the Passive command's. The number on the icon is how many more activations of the unit the buff lasts;
actions in a bonus phase are boosted too and don't use it up. Enemies with these buffs show the icons too.

A unit whose attacks are enhanced with an element, by an item, a passive ability or a timed buff, shows that element's
attack icon there too. A permanent enhancement shows no number; a timed one shows its remaining turns. The game lets
several elements be active together and applies all of them; each shows its icon. An enhancement that applies to one
skill only shows no icon.

In battle, while an ability that applies status effects and deals no damage is focused, an enemy that is immune to all
of them shows "Immune", and one that resists at least one of them shows "Resisted", with the looks the game uses for
elements. The game shows these only for elements. Enemies that aren't analysed show nothing, as for elements.

While a spell that Reflect bounces is focused, every enemy with Reflect shows the game's REFLECT logo in place of
"Weak", "Resisted" and the like, analysed or not. Abilities, items and spells that go through Reflect show none. Every
party member with Reflect shows the REFLECT logo too, where the game shows a broken unit's BREAK logo.

The mod changes the game's tables in memory while the game runs, at its start and after every map load, and draws the
indications in battle. It changes no game file and saves nothing: without the mod, the game shows its own icons again at the next start.

## Installation

The mod needs UE4SS, installed as the game's other UE4SS mods need it. Copy the `BetterEffectIcons` folder into
`FFRS\Binaries\Win64\ue4ss\Mods` in the game's folder. Deleting the folder removes it.

Load it after other mods that change skills or status effects (in UE4SS's `mods.txt`, list it below them): the icons
for Focus, Focus Magic and element enhancements use status effect values that nothing else uses at the time the mod
starts.

## Building and testing

There's nothing to build: the `BetterEffectIcons` folder is the mod. `.github/workflows/ci.yml` has the tools, their
versions and the commands CI runs:

- formatting with [StyLua](https://github.com/JohnnyMorganz/StyLua): `stylua --check .`
- static checks with [EmmyLua](https://github.com/EmmyLuaLs/emmylua-analyzer-rust):
  `emmylua_check --warnings-as-errors .`
- tests with [busted](https://lunarmodules.github.io/busted/) on Lua 5.4: `busted --coverage`

The code that reads and writes the game's tables runs only inside the game. To try a checkout there,
`tools/switch-game-mod.ps1 checkout` links it into the game's `Mods` folder in place of an installed copy, and
`tools/switch-game-mod.ps1 installed` swaps back; UE4SS writes what the mod logs to `ue4ss\UE4SS.log`.

## AI disclaimer

This project is AI-assisted: [Claude Code](https://claude.com/claude-code) does most of the implementation, under the
direction and review of the maintainer. Commits written by Claude carry a `Co-Authored-By: Claude` trailer, and
everything it posts on GitHub is marked as generated with Claude Code.

## License

[MIT](LICENSE)
