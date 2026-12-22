# Rune UI tools

The tests and the build tools of Rune UI. [MANUAL.md](MANUAL.md) lists every key and setting.

## Test

Run `npm install` once, then `npm test`. GitHub runs it on every push and pull request. It runs these checks:

1. `node tools/check-lua.js` checks the Lua files without the game.
2. `node tools/check-art.js` checks that the mod writes the pictures back byte for byte.
3. `node tools/make-readme-txt.js --check` fails when `RuneUI/README.txt` is out of date with the manual.
4. `node tools/run-tests.js` runs every `tools/test-*.js` file.

Each test runs a part of the Lua against fake game objects, and the comment at its top says what it covers. To run one:

```
node tools/test-<name>.js
```

## Build

- `node tools/make-readme-txt.js` writes `RuneUI/README.txt`, the README that players get inside the zip. It reads the Install, Keys and Files sections of `MANUAL.md`. Run it after you change the manual.
- `node tools/make-zip.js` builds the release zip, `RuneUI-<version>.zip`, in the repo root.

## Art

The pictures are in `RuneUI/Art`. CurseForge does not accept `.png` files in a Dragonwilds mod, so `RuneUI/Scripts/art.lua` holds them as text, and the mod writes them back when the game starts. Do not edit `art.lua` by hand. To change a picture, open an issue or send the new `.png` file.
