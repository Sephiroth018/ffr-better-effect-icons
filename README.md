# Better Effect Icons

A [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) Lua mod for Final Fantasy Resonance (Steam). The game shows one generic
icon for every ability that gives a buff or a debuff. The goal of this mod is to show the icon of the effect the ability
applies instead, the same icon the game shows on a unit that has the effect.

The mod is in early development: it loads, but doesn't change any icon yet.

## Installation

The mod needs UE4SS, installed as the game's other UE4SS mods need it. Copy the `BetterEffectIcons` folder into
`FFRS\Binaries\Win64\ue4ss\Mods` in the game's folder. It changes no game file, so deleting the folder removes it.

## Building

There's nothing to build: the `BetterEffectIcons` folder is the mod. Formatting and static checks run in CI;
`.github/workflows/ci.yml` has the tools, their versions and the commands.

## AI disclaimer

This project is AI-assisted: [Claude Code](https://claude.com/claude-code) does most of the implementation, under the
direction and review of the maintainer. Commits written by Claude carry a `Co-Authored-By: Claude` trailer, and
everything it posts on GitHub is marked as generated with Claude Code.

## License

[MIT](LICENSE)
