-- Plain-lua smoke tests for the arena simulation (run: lua tests/test_arena.lua)
package.path = "?.lua;" .. package.path
math.randomseed(42)

local arena = require("main.arena")

local function fail(msg) error(msg, 2) end
local function assert_eq(a, b, msg)
	if a ~= b then fail((msg or "") .. " expected " .. tostring(b) .. " got " .. tostring(a)) end
end
local function assert_true(cond, msg)
	if not cond then fail(msg or "expected true") end
end

-- helper to call arena functions (handles kebab-case keys)
local function call(name, ...) return arena[name](...) end

-- new state
local st = arena["new-state"]()
assert_eq(st.phase, "title")
assert_eq(st.mode, nil)
assert_eq(st.elixir, 5.0)

-- build towers
arena["build-towers"](st)
assert_eq(#st.towers, 6, "6 towers total")
local pt, et = 0, 0
for _, t in ipairs(st.towers) do
	if t.team == "bottom" then pt = pt + 1 else et = et + 1 end
end
assert_eq(pt, 3, "3 player towers")
assert_eq(et, 3, "3 enemy towers")

-- build hand
arena["build-hand"](st)
assert_eq(#st.hand, 4, "4 cards in hand")
assert_eq(#st.queue, 4, "4 cards in queue")

-- play card cycles hand
local first_card = st.hand[1]
arena["play-card"](st, 1)
assert_eq(st.hand[1] ~= first_card or #st.queue > 0, true, "hand cycled")
assert_eq(#st.hand, 4, "hand still has 4 cards")

-- deploy unit
st.elixir = 10
local before = #st.units
arena["deploy-unit"](st, "ballet", 0, 100, "bottom")
assert_eq(#st.units, before + 1, "unit deployed")
local u = st.units[#st.units]
assert_eq(u.card, "ballet")
assert_eq(u.team, "bottom")

-- deploy building
arena["deploy-building"](st, "speaker", 50, 100, "bottom")
local b = st.units[#st.units]
assert_eq(b.card, "speaker")
assert_eq(b.archetype, "building")

-- cast spell
arena["cast-spell"](st, "firehoop", 0, 0)
assert_true(st["deploy-count"] > 0, "spell cast counted")

-- step runs without error
st.mode = "arena"
for _ = 1, 60 do arena.step(st, 1 / 60) end
assert_true(st.t > 0, "time advanced")

-- elixir regenerates
st.elixir = 0
st.elixir_timer = 0
for _ = 1, 200 do arena.step(st, 1 / 60) end
assert_true(st.elixir > 0, "elixir regenerated")

-- god mode
arena["toggle-god-mode"](st)
assert_eq(st["god-mode"], true)
assert_eq(st.elixir, arena["elixir-cap"])
arena["toggle-god-mode"](st)
assert_eq(st["god-mode"], false)

-- pause
arena["toggle-pause"](st)
assert_eq(st.paused, true)
local t_before = st.t
arena.step(st, 1 / 60)
assert_eq(st.t, t_before, "paused: time frozen")
arena["toggle-pause"](st)
assert_eq(st.paused, false)

-- speed mult
arena["set-speed-mult"](st, 2.0)
assert_eq(st["speed-mult"], 2.0)
arena["set-speed-mult"](st, 999)
assert_eq(st["speed-mult"], 5.0)

-- dmg mult
arena["set-dmg-mult"](st, 3.0)
assert_eq(st["dmg-mult"], 3.0)

-- hp mult
arena["set-hp-mult"](st, 0.5)
assert_eq(st["hp-mult"], 0.5)

-- reset
arena["reset-arena"](st)
assert_eq(#st.units, 0, "units cleared")
assert_eq(#st.towers, 6, "towers rebuilt")
assert_eq(st.winner, nil, "winner cleared")

-- combat: deploy two units near each other
arena["reset-arena"](st)
st.elixir = 10
arena["deploy-unit"](st, "ballet", 0, 0, "bottom")
arena["deploy-unit"](st, "ballet", 30, 0, "top")
local u1, u2 = st.units[1], st.units[2]
local hp1b, hp2b = u1.hp, u2.hp
for _ = 1, 300 do arena.step(st, 1 / 60) end
assert_true(u1.hp < hp1b or u2.hp < hp2b, "combat happened")

-- tower targeting: deploy unit right next to enemy king
arena["reset-arena"](st)
st.elixir = 10
-- enemy king is at row 2, col 16 -> world (0, 182)
local kx, ky = arena["grid->world"](16, 2)
arena["deploy-unit"](st, "ballet", kx, ky - 40, "bottom")
local thp_before
for _, t in ipairs(st.towers) do
	if t.team == "top" and t.type == "king" then thp_before = t.hp end
end
for _ = 1, 300 do arena.step(st, 1 / 60) end
local thp_after
for _, t in ipairs(st.towers) do
	if t.team == "top" and t.type == "king" then thp_after = t.hp end
end
assert_true(thp_after < thp_before, "tower took damage from unit")

-- win condition: deploy right next to weakened enemy king
arena["reset-arena"](st)
for _, t in ipairs(st.towers) do
	if t.team == "top" and t.type == "king" then t.hp = 1; t.alive = true end
end
st.elixir = 10
local kx, ky = arena["grid->world"](16, 2)
arena["deploy-unit"](st, "tango", kx, ky - 30, "bottom")
for _ = 1, 600 do
	arena.step(st, 1 / 60)
	if st.winner then break end
end
assert_eq(st.winner, "bottom", "player won by destroying king")

-- grid/world conversion
local wx, wy = arena["grid->world"](15.5, 9)
assert_true(math.abs(wx) < 1, "center col ~0")

-- side-of
assert_eq(arena["side-of"](5), "top", "row 5 is top")
assert_eq(arena["side-of"](15), "bottom", "row 15 is bottom")

-- auto-spawn
arena["reset-arena"](st)
arena["toggle-auto-spawn"](st)
assert_eq(st["auto-spawn"], true)
st.elixir = 10
arena["toggle-god-mode"](st)
for _ = 1, 200 do arena.step(st, 1 / 60) end
assert_true(#st.units > 0, "auto-spawn deployed units")

-- splash damage
arena["reset-arena"](st)
arena["deploy-unit"](st, "ballet", 0, 0, "bottom")
arena["deploy-unit"](st, "ballet", 10, 0, "bottom")
arena["deploy-unit"](st, "ballet", -10, 0, "bottom")
arena["splash-damage"](st, 0, 0, 3.0, 999, "top")
arena.step(st, 1 / 60)
assert_true(#st.units < 3, "splash killed multiple units")

-- heal area
arena["reset-arena"](st)
arena["deploy-unit"](st, "ballet", 0, 0, "bottom")
local hu = st.units[1]
hu.hp = 10
arena["heal-area"](st, 0, 0, 3.0, 50)
assert_true(hu.hp > 10, "heal worked")

-- projectile
arena["reset-arena"](st)
arena["deploy-unit"](st, "ballet", 0, 0, "bottom")
local pu = st.units[1]
arena["spawn-projectile"](st, 100, 0, pu, 10, "top")
assert_eq(#st.projectiles, 1, "projectile spawned")
for _ = 1, 360 do arena.step(st, 1 / 60) end
assert_eq(#st.projectiles, 0, "projectile expired or hit")

print("all arena tests OK")
