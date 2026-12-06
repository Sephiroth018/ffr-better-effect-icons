# Better Effect Icons

A [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) Lua mod for Final Fantasy Resonance (Steam). The game shows one generic
icon for every ability that gives a buff or a debuff. This mod shows the icon of the status effect the ability applies
instead, the same icon the game shows on a unit that has the effect: in the skill lists and in the battle command list.

- Only abilities with the generic buff or debuff icon change; attacks, element spells and heals keep their icon.
- An ability with several status effects shows the first one that has an icon, preferring those its target gets over
  those its user or the user's party gets.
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
of those it would get shows "Immune", and one that resists at least one of them shows "Resisted", with the looks the
game uses for elements, the only resistances it shows itself. Enemies that aren't analysed show nothing, as for elements.

While a spell that Reflect bounces is focused, every enemy with Reflect shows the game's REFLECT logo in place of
"Weak", "Resisted" and the like, analysed or not. Abilities, items and spells that go through Reflect show none. Every
party member with Reflect shows the REFLECT logo too, where the game shows a broken unit's BREAK logo.

The mod changes the game only in memory: it changes no game file and saves nothing, so without it the game shows its own
icons again at the next start.

## Installation

The mod needs UE4SS; it's tested with UE4SS's experimental 3.0.1 build. Copy the `BetterEffectIcons` folder into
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
`tools/switch-game-mod.ps1 checkout` makes UE4SS load only the checkout and the development tools, with hot reload on,
from a separate `ue4ss\DevMods` folder; the regular `Mods` folder stays as it is. `tools/switch-game-mod.ps1 installed`
restores UE4SS's settings and loads the regular mods again. UE4SS writes what the mod logs to `ue4ss\UE4SS.log`.

## AI disclaimer

This project is AI-assisted: [Claude Code](https://claude.com/claude-code) does most of the implementation, under the
direction and review of the maintainer. Commits written by Claude carry a `Co-Authored-By: Claude` trailer, and
everything it posts on GitHub is marked as generated with Claude Code.

## License

[MIT](LICENSE)
