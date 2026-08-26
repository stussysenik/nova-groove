# SESSION — NOVA GROOVE build log

**Intent:** build a 16-bit retro rogue-lite "dancer's journey" in Defold where
levelling up is the core loop; user is a Lisp person → Fennel core; frequent
git history reflecting progress; private GitHub repo.

**Flow (5-steps, compressed):** challenged scope → deleted physics/tilemaps/
per-enemy scripts/shop UI/projectiles → simplest viable design: one director
object + pure sim module + dynamic GUI + fully procedural assets → riskiest
assumption first (blind-written Defold formats; art quality) → build.

**Key decisions & rationale**
- Pure Fennel sim (`UI = f(state)`): unit-testable in plain lua, Lisp-canonical.
- Compile-to-Lua (committed) so Defold needs zero build tooling.
- No camera: 960×540 canvas, world = screen units, z-layers in [-1,1]. Fewer
  moving parts than orthographic camera math.
- Procedural sprites (parametric humanoid + auto-outline) and stdlib WAV synth:
  no binary assets in git, palette is one dict.
- Rhythm as the hook: on-beat attacks build combo (score), off-beat breaks it —
  "dancer" fantasy without a full rhythm engine.
- Meta progression: SP = stage×2+level, +1 max HP per 5 SP. Shop UI deleted;
  the title screen *is* the shop.

**Friction found by tests (ralph-style iterations)**
1. Spawn-distance assertion ran after enemies had walked — test bug.
2. Gems dropped adjacent → instantly collected → "no gems" — asserted the
   invariant (XP rises) instead of leftovers.
3. Idle draft-wait let a swarm kill the player — loops now attack + survive.
4. Fennel: `(st.player)` is a call, not field access; `unless` isn't core.
   Both caught by compile/test loop, fixed in one pass each.

**Result:** all milestones committed per-layer; lifecycle suite green against
compiled Fennel; project opens in Defold editor as-is.

**Deferred (conscious):** mobile/touch input, boss stages, audio-reactive
visuals, sprite-side facing flip, pause menu.
