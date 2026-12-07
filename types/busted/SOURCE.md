# Source

`busted.lua` holds type definitions for busted's test globals, from `library/busted.lua` in
[LuaCATS/busted](https://github.com/LuaCATS/busted) at commit `5ed85d0e016a5eb5eca097aa52905eedf1b180f1` (2022-11-23),
on its default branch. The repository has no license file, still none when checked again on 2026-12-07. The
definitions were derived from the busted project itself, which is under the MIT license, and this repository assumes
that MIT still applies to them.

It's replaced as a whole and never edited. To update it, fetch it at a new commit with
`gh api -H "Accept: application/vnd.github.raw" "repos/LuaCATS/busted/contents/library/busted.lua?ref=<commit>"`, write
the output over the file, and update the commit and its date above. The file's `git hash-object` must equal the `sha`
the same `gh api` call returns with `--jq .sha` instead of the raw `Accept` header.
