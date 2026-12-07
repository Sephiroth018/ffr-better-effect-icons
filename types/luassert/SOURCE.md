# Source

The `.lua` files here are type definitions for luassert, the assertion library busted uses, from the `library` folder
of [LuaCATS/luassert](https://github.com/LuaCATS/luassert) at commit `d3528bb679302cbfdedefabb37064515ab95f7b9`
(2023-01-21), on its default branch, with their paths below `library` kept. The repository has no license file, still
none when checked again on 2026-12-07. The definitions were derived from the luassert project itself, which is under
the MIT license, and this repository assumes that MIT still applies to them.

They're replaced as a whole and never edited. To update them, fetch each file under `library` at a new commit with
`gh api -H "Accept: application/vnd.github.raw" "repos/LuaCATS/luassert/contents/library/<path>?ref=<commit>"`, write
the output over the files (adding new ones and deleting removed ones), and update the commit and its date above. Each
file's `git hash-object` must equal the `sha` the same `gh api` call returns with `--jq .sha` instead of the raw
`Accept` header.
