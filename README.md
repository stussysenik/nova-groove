# NOVA GROOVE — a dancer's journey

A 16-bit retro **rogue-lite rhythm survivor** built for [Defold](https://defold.com).
You are a club dancer holding the floor against the noise. Everything levels:
you, the crowd, the beat. Die, and your **Style Points** make the next run
stronger — that's the journey.

![sheet](assets/sprites/_sheet.png)

## Play

1. Install the [Defold editor](https://defold.com/download/).
2. `File → Open Project...` → select this folder → `Project → Build` (⌘B).

| Input | Action |
| --- | --- |
| WASD / arrows | move |
| Space | attack — **land it on the beat (132 BPM) for combo + full damage** |
| Shift | dash (i-frames; damages enemies with *Slide Tackle*) |
| 1 / 2 / 3 or click | pick a level-up card |

Kill enemies → collect groove gems → XP fills → **LEVEL UP**: draft 1 of 3
upgrades (10 in the pool, each capped — builds diverge). Clear the stage's
wave, next stage hits harder (rushers at 2, brutes at 3, +HP/+speed scaling).
On death you earn Style Points = `stage×2 + level`; every 5 SP = +1 starting
max HP (persisted via `sys.save`).

## Architecture (UI = f(state))

```
fnl/game.fnl      PURE simulation: beat clock, combat, waves, drafts, SP.
                  No Defold APIs. Canonical source (Lisp).
fnl/upgrades.fnl  10-upgrade draft pool, pure data + pure fns.
fnl/meta.fnl      Persistent Style Points (sys.save, test-safe).
main/*.lua        COMPILED from fnl/ by scripts/build-fnl.sh (committed).
main/main.script  Bridge: mirrors sim state onto game objects, input, events→fx/sfx.
main/hud.gui_script  HUD built 100% dynamically (UI = f(state)); .gui is just wiring.
assets/gen_assets.py  Generates ALL art (Pillow) + chiptune WAVs (stdlib synth).
tests/test_game.lua   Plain-lua lifecycle tests over the compiled sim.
scripts/ralph.sh      Goal loop: iterate opencode until tests+syntax hold.
```

Design rules: the sim never touches Defold; the bridge never decides gameplay;
the HUD never computes. Data flows one way: `input → step(state) → events → fx`.

## Workflow

```sh
scripts/build-fnl.sh      # edit fnl/*.fnl, then recompile (luac-gated)
lua tests/test_game.lua   # sim lifecycle: title→run→draft→stage2→death→SP
python3 assets/gen_assets.py   # regenerate sprites + audio
scripts/ralph.sh          # autonomous fix loop until the promise holds
```

## Tuning knobs

`fnl/game.fnl`: `BPM` (beat window scales with it), `ARENA-W/H`,
`enemy-types` table. `main/main.script`: `SCALE` (pixel chunkiness), tile grid.
Palette lives in `assets/gen_assets.py` — one dict, whole game recolors.
