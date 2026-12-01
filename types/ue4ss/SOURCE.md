# Source

`Types.lua` is UE4SS's own Lua type definition file, and `LICENSE` is UE4SS's license (MIT), both from
[UE4SS-RE/RE-UE4SS](https://github.com/UE4SS-RE/RE-UE4SS):

- `Types.lua` from `assets/Mods/shared/Types.lua`
- `LICENSE` from `LICENSE`
- at commit `f277aab8fb34cfe52d3b4882d8cb0d69259be70a` (2026-11-28), on `main`

Both are replaced as a whole and never edited. To update them, fetch both at a new commit with
`gh api -H "Accept: application/vnd.github.raw" "repos/UE4SS-RE/RE-UE4SS/contents/<path>?ref=<commit>"`, write the
output over the files, and update the commit and its date above. Each file's `git hash-object` must equal the `sha` the
same `gh api` call returns with `--jq .sha` instead of the raw `Accept` header.
