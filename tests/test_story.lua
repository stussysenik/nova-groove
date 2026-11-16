-- Plain-lua smoke tests for the story mode (run: lua tests/test_story.lua)
package.path = "?.lua;" .. package.path

local story = require("main.story")

local function fail(msg) error(msg, 2) end
local function assert_eq(a, b, msg)
	if a ~= b then fail((msg or "") .. " expected " .. tostring(b) .. " got " .. tostring(a)) end
end
local function assert_true(cond, msg)
	if not cond then fail(msg or "expected true") end
end

-- helpers
local function get(st, k) return st[k] end
local function set(st, k, v) st[k] = v end
local sc = story["start-chapter"]
local um = story["use-move"]

-- new state
local st = story["new-state"](0)
assert_eq(get(st, "phase"), "story_select")
assert_eq(get(st, "mode"), "story")
assert_eq(get(st, "player-stamina"), 100)

-- start chapter
sc(st, 1)
assert_eq(get(st, "phase"), "story_battle")
assert_eq(get(st, "chapter-idx"), 1)
assert_eq(get(st, "current-crew"), "spinkers")
assert_eq(get(st, "enemy-stamina"), 80)
assert_eq(get(st, "bars-left"), 16)
assert_eq(get(st, "bpm"), 95)

-- use move
local before = get(st, "enemy-stamina")
set(st, "player-energy", 10)
um(st, "freeze")
assert_true(get(st, "enemy-stamina") < before, "move damaged enemy")
assert_true(get(st, "last-move") == "freeze", "move recorded")

-- step runs
for _ = 1, 60 do story.step(st, 1 / 60) end
assert_true(get(st, "t") > 0, "time advanced")

-- energy regenerates
set(st, "player-energy", 0)
set(st, "beat-t", 0)
set(st, "beat", 0)
story.step(st, 1 / 60)
local guard = 0
while get(st, "player-energy") < 1 and guard < 200 do
	story.step(st, 1 / 60)
	guard = guard + 1
end
assert_true(get(st, "player-energy") >= 1, "energy regenerated on beat")

-- win condition: deplete enemy stamina
sc(st, 1)
set(st, "player-energy", 100)
set(st, "enemy-stamina", 5)
um(st, "freeze")
assert_eq(get(st, "phase"), "story_win", "won battle")
assert_eq(get(st, "result"), "win", "result is win")

-- lose condition: player stamina depleted
sc(st, 1)
set(st, "player-stamina", 1)
set(st, "player-energy", 0)
set(st, "beat", 3)
story.step(st, 1 / 60)
guard = 0
while get(st, "phase") == "story_battle" and guard < 500 do
	story.step(st, 1 / 60)
	guard = guard + 1
end
assert_true(get(st, "phase") == "story_lose" or get(st, "phase") == "story_win", "battle ended")

-- all chapters have valid crews
for i, ch in ipairs(story.chapters) do
	assert_true(story.crews[ch.crew], "chapter " .. i .. " has valid crew")
	assert_true(ch.bpm > 0, "chapter " .. i .. " has bpm")
	assert_true(ch.bars > 0, "chapter " .. i .. " has bars")
	assert_true(ch["enemy-stamina"] > 0, "chapter " .. i .. " has stamina")
end

-- all moves have valid styles
for id, m in pairs(story.moves) do
	assert_true(story.styles[m.style], "move " .. id .. " has valid style")
	assert_true(m.power > 0, "move " .. id .. " has power")
	assert_true(m.cost > 0, "move " .. id .. " has cost")
end

-- all crew styles exist
for id, c in pairs(story.crews) do
	assert_true(story.styles[c.style], "crew " .. id .. " has valid style")
end

-- chapter progression
sc(st, 1)
assert_eq(get(st, "current-crew"), "spinkers")
sc(st, 2)
assert_eq(get(st, "current-crew"), "funk_chexs")
sc(st, 3)
assert_eq(get(st, "current-crew"), "electric_boogaloo")
sc(st, 4)
assert_eq(get(st, "current-crew"), "beats_kings")
sc(st, 5)
assert_eq(get(st, "current-crew"), "floor_lords")
sc(st, 6)
assert_eq(get(st, "current-crew"), "glamour_guns")

print("all story tests OK")
