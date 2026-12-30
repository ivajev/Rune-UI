# Rune UI

A UE4SS Lua mod that changes the HUD of RuneScape: Dragonwilds. The repo is public.

## Commands

- `npm install`: installs the two packages that the tests use.
- `npm test`: the fast tests. They need no game.
- `node tools/test-<name>.js`: one test.
- `node tools/make-readme-txt.js`: writes `RuneUI/README.txt` from `tools/MANUAL.md`.
- `node tools/make-zip.js`: builds the release zip in the root of the repo.

## Rules

- `main` on GitHub takes a commit only after its `test` check is green. This is also true for a change of a document.
- A release changes `VERSION` in `RuneUI/Scripts/main.lua` and the changelog together.
- A new key or setting also goes in `tools/MANUAL.md`. Then write `README.txt` again.
- A new part goes in its own file, and `wiring.lua` adds it with `AddPart`. The step runs the parts in that order.
- A part drops every handle into the old world in its `Forget`.
- A key handler runs on a thread of UE4SS, not on the game thread. It only changes fields that exist, and the step does the rest.

## Where things are

- The zip holds `RuneUI/` without its `.png` files and `config.txt`, and the `LICENSE` of the root.
- `RuneUI/Scripts/art.lua` holds the pictures of `RuneUI/Art` as text. The program that makes it is not in this repo: for a changed picture, follow "Art" in `tools/README.md`.

## Traps

- The game closes and `pcall` catches nothing: the code touched a dead object of the engine. Check `IsValid()` before each use, also on what a property or a call gives back. It stays true for an object that the engine is destroying, so for objects of the world do as `Alive` in `bigmap.lua` does.
- The game closes after a picture was shown once: the engine frees a picture that only Lua holds. Load it again and give it to a widget in the same call.
- The game closes when the style of a live button changes. Leave the style of the game's buttons alone.
- The game closes when code walks through the children of `CostBox`, the rune cost of a spell. Take a widget in it by its name.
- The game closes at the second call that takes the same hit result: give each such call a new, empty table. A plain list that an engine call fills is the other way round: UE4SS keeps every such table, so empty one and use it again (`Out` in `nearby.lua`).
- The FPS falls and the `perf:` lines in `UE4SS.log` show nothing: look for a hook on a `/Game/` function, and remove it.
- The game stutters: a search of all widgets is slow. Take widgets from `finder.lua`, and never search on a timer.
- `check-lua.js` stops above 200 top-level locals in a file: Lua allows no more. Split the file.
