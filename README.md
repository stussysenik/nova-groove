# NOVA GROOVE

A 16-bit rhythm survivor where attacks on the beat deal full damage.

**Reviewed 2026-11-27** · 2026-08-26 → 2026-11-16 · 7 commits

- **What it is** — A Defold rogue-lite with waves, upgrade drafts, and persistent Style Points.
- **Focus** — Make rhythm timing matter in a survivor loop instead of decorating it with music.
- **Learning outcome** — Ship a playable game whose rules stay testable outside the engine.
- **Innovation** — The whole simulation is pure Fennel compiled to Lua; Defold scripts only mirror state into game objects.
- **Build** — 82 days, 7 commits

## Screenshots / evidence

![Generated sprite sheet](assets/sprites/_sheet.png)
Sheet produced by `assets/gen_assets.py`, which also synthesizes the chiptune WAVs.

## Run

```sh
scripts/build-fnl.sh
lua tests/test_game.lua
python3 assets/gen_assets.py
scripts/ralph.sh
```

Open the folder in the Defold editor, then `Project → Build` (⌘B).

## Details

- WASD or arrows move, Space attacks on the 132 BPM beat, Shift dashes, and 1/2/3 pick upgrades.
- `sys.save` stores Style Points as `stage×2 + level`; every 5 SP adds starting max HP.
