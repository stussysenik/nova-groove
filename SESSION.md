# SESSION — NOVA GROOVE build log

**Intent:** build a 16-bit retro dance-game trilogy in Defold: (1) rogue-
"dancer's journey" where levelling is the core loop; (2) Clash Royale-style
arena sandbox for dancer battles; (3) explicit breakdance story mode with
six dance styles and crew battles. Lisp person → Fennel core; frequent git
history; private GitHub repo.

**Flow (5-steps, compressed):** challenged scope → deleted physics/tilemaps/
per-enemy scripts/shop UI/projectiles → simplest viable design: one director
object + pure sim module + dynamic GUI + fully procedural assets → riskiest
assumption first (blind-written Defold formats; art quality) → build →
extend to arena sandbox → extend to breakdance story.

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
- Arena mode: Clash Royale mechanics — elixir economy, 4-card hand + queue,
  32×18 grid with river + bridges, troop pathfinding, tower targeting.
- Story mode: explicit breakdance campaign — 6 dance styles (breaking,
  popping, locking, hip hop, house, waacking), 6 crews, narrative battles
  with stamina/energy/combo mechanics.

**Friction found by tests (ralph-style iterations)**
1. Spawn-distance assertion ran after enemies had walked — test bug.
2. Gems dropped adjacent → instantly collected → "no gems" — asserted the
   invariant (XP rises) instead of leftovers.
3. Idle draft-wait let a swarm kill the player — loops now attack + survive.
4. Fennel: `(st.player)` is a call, not field access; `unless` isn't core.
   Both caught by compile/test loop, fixed in one pass each.
5. Fennel `return` only works in tail position of the function body — not
   inside `if`/`do` blocks. Restructured early-exit patterns to use `if`
   wrapping the rest of the function body.
6. Fennel `(. obj :dead)` vs `obj.dead` — the latter compiles to a function
   call. Always use `(. obj :key)` for boolean field access.
7. Fennel tables with keyword keys compile as hash maps, not arrays — use
   `[...]` for arrays, `{...}` only for dictionaries with string keys.
8. `__fnl_global__` prefix in compiled output means Fennel can't find a
   local — usually a forward-reference or scope issue.

**Result:** three complete game modes (rogue-lite, arena sandbox, breakdance
story); all compile from Fennel; three test suites green; project opens in
Defold editor as-is.

**Deferred (conscious):** mobile/touch input, boss stages, audio-reactive
visuals, sprite-side facing flip, pause menu, story mode move unlocking
persistence, online leaderboards.
