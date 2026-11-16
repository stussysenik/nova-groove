-- Plain-lua smoke tests for the pure simulation (run: lua tests/test_game.lua)
package.path = "?.lua;" .. package.path
math.randomseed(42)

local game = require("main.game")
local upgrades = require("main.upgrades")
local meta = require("main.meta")

local function fail(msg)
	error(msg, 2)
end

-- meta (no sys in plain lua -> defaults, no crash)
local m = meta.load()
assert(m.sp == 0 and m.best == 0 and m.runs == 0)
m = meta.earn(m, 7, 3)
assert(m.sp == 7 and m.best == 3 and m.runs == 1)
assert(meta.bonus_maxhp(m) == 1)

-- upgrades: deterministic roll via injected rng
local up = { power = 6 } -- power maxed
local offers = upgrades.roll(up, function(n) return 1 end)
assert(#offers == 3)
for _, d in ipairs(offers) do
	assert(d.id ~= "power", "maxed upgrade must not be offered")
end
assert(#upgrades.roll({ dashdmg = 1, vamp = 2, tempo = 3, thorns = 2, greed = 3,
	magnet = 4, vitality = 4, reach = 5, swift = 5, power = 6,
	fury = 4, frost = 3, chain = 2, regen = 3,
	luck = 3, multikill = 2, timestop = 1, afterimage = 2 },
	function(n) return 1 end) == 0, "all maxed -> no offers")

-- title -> run
local st = game.new_state(m.sp)
assert(st.phase == "title")
game.start_run(st)
assert(st.phase == "playing" and st.stage == 1)
assert(st.player.hp == 4) -- meta bonus +1

-- sim runs; check spawn distance the moment the first enemy appears
-- (later they legitimately close in -- they seek the player)
local guard = 0
while #st.enemies == 0 and guard < 300 do
	guard = guard + 1
	game.step(st, 1 / 60, { mx = 0, my = 0 })
end
assert(#st.enemies > 0, "enemies must spawn")
for _, e in ipairs(st.enemies) do
	assert(e.x * e.x + e.y * e.y > 100 * 100, "spawns must start far away")
end

-- movement moves the player and clamps to arena
local x0 = st.player.x
for _ = 1, 30 do game.step(st, 1 / 60, { mx = 1, my = 0 }) end
assert(st.player.x > x0, "player must move right")

-- on-beat attack builds combo (beat-t near 0 = on beat)
st["beat-t"] = 0.001
st["combo-t"] = 1.0
st["hitstop"] = 0
game.step(st, 1 / 60, { attack = true })
assert(st.combo == 1, "on-beat attack builds combo")

-- off-beat attack resets combo (beat-t near BEAT*0.4 = off beat)
st["beat-t"] = game.beat * 0.4
st["combo-t"] = 1.0
st["hitstop"] = 0
game.step(st, 1 / 60, { attack = true })
assert(st.combo == 0, "off-beat attack resets combo")

-- nuke the stage; magnet maxed so every gem drop is hoovered -> XP rises
st.player.up.power = 50
st.player.magnet = 100000
local xp0 = st.xp
for _ = 1, 8 do
	st.player.hp = st.player.maxhp -- keep the run alive through contact damage
	st["beat-t"] = 0.001
	game.step(st, 1 / 60, { attack = true })
	for _ = 1, 20 do game.step(st, 1 / 60, {}) end
end
assert(st.phase ~= "dead", "run must survive the nuke")
assert(st.stats.kills > 0, "kills recorded")
assert(st.xp > xp0, "gem drops granted XP")

-- reach the level-up draft (keep attacking + invulnerable so only the
-- draft transition can end the phase)
local guard = 0
while st.phase == "playing" and guard < 600 do
	guard = guard + 1
	st.player.hp = st.player.maxhp
	st.player.inv = 0.5
	st["beat-t"] = 0.001
	game.step(st, 1 / 60, { attack = true })
end
assert(st.phase == "draft", "expected draft, got " .. tostring(st.phase))
assert(#st.offers == 3, "draft offers 3 upgrades")

-- choose -> playing again, count applied
local def = st.offers[1]
assert(game.choose_upgrade(st, 1))
assert(st.phase == "playing")
assert(st.player.up[def.id] == 1, "upgrade applied once")

-- survive to next stage (attacks clear waves; hp topped so nothing else can kill)
guard = 0
local stage0 = st.stage
while st.phase == "playing" and st.stage == stage0 and guard < 3000 do
	guard = guard + 1
	st.player.hp = st.player.maxhp
	st.player.inv = 0.5
	st["beat-t"] = 0.001
	game.step(st, 1 / 60, { attack = true })
end
assert(st.stage == stage0 + 1, "stage must advance, got " .. tostring(st.stage))

-- death -> dead phase with Style Points earned
st.player.hp = 1
st.player.inv = 0
table.insert(st.enemies, { id = 9999, type = "brute", x = st.player.x + 5,
	y = st.player.y, hp = 9999, speed = 0, dmg = 2, r = 30, score = 0, xp = 0,
	kx = 0, ky = 0, ["hurt-t"] = 0 })
game.step(st, 1 / 60, {})
assert(st.phase == "dead", "expected dead, got " .. tostring(st.phase))
assert(st["sp-earned"] > 0, "style points earned")
assert(st.player.hp == 0)

-- step is inert while dead
local score_before = st.score
game.step(st, 1 / 60, { attack = true, dash = true, mx = 1, my = 1 })
assert(st.score == score_before and st.phase == "dead")

print("all game tests OK")
