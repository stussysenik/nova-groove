local upgrades = require("main.upgrades")
local BPM = 132
local BEAT = (60 / BPM)
local ARENA_W = 430
local ARENA_H = 245
local enemy_types = {drone = {hp = 2, speed = 120, dmg = 1, r = 26, score = 10, xp = 1, special = nil}, rusher = {hp = 1, speed = 225, dmg = 1, r = 22, score = 15, xp = 1, special = nil}, brute = {hp = 6, speed = 85, dmg = 2, r = 34, score = 30, xp = 2, special = nil}, shocker = {hp = 3, speed = 100, dmg = 1, r = 24, score = 20, xp = 2, special = "chain"}, shielder = {hp = 8, speed = 70, dmg = 1, r = 30, score = 25, xp = 2, special = "shield"}, bomber = {hp = 2, speed = 140, dmg = 3, r = 20, score = 25, xp = 2, special = "explode"}, healer = {hp = 4, speed = 90, dmg = 0, r = 28, score = 30, xp = 3, special = "heal-aura"}}
local biome_order = {"neon-city", "red-desert", "void-depths", "frozen-core"}
local biomes = {["neon-city"] = {name = "NEON CITY", ["enemy-pool"] = {drone = 5, rusher = 3, shocker = 2}, hazard = "none", intensity = 1.0, boss = "overload", theme = 0}, ["red-desert"] = {name = "RED DESERT", ["enemy-pool"] = {rusher = 4, brute = 3, shielder = 3}, hazard = "spikes", intensity = 1.3, boss = "juggernaut", theme = 1}, ["void-depths"] = {name = "VOID DEPTHS", ["enemy-pool"] = {shocker = 3, bomber = 3, healer = 2, drone = 2}, hazard = "portals", intensity = 1.6, boss = "matriarch", theme = 2}, ["frozen-core"] = {name = "FROZEN CORE", ["enemy-pool"] = {shielder = 4, brute = 2, rusher = 2, bomber = 2}, hazard = "walls", intensity = 2.0, boss = "frost-tyrant", theme = 3}}
local function biome_for_stage(stage)
  local idx = math.min(math.floor((math.max(0, (stage - 1)) / 4)), (#biome_order - 1))
  return biome_order[(idx + 1)]
end
local function biome_data(stage)
  return biomes[biome_for_stage(stage)]
end
local boss_types = {overload = {name = "OVERLOAD", hp = 40, speed = 60, dmg = 2, r = 50, score = 200, xp = 10, phases = {{["hp-pct"] = 0.66, atk = "laser-sweep"}, {["hp-pct"] = 0.33, atk = "drone-swarm"}}}, juggernaut = {name = "JUGGERNAUT", hp = 70, speed = 40, dmg = 3, r = 60, score = 350, xp = 15, phases = {{["hp-pct"] = 0.5, atk = "charge"}}}, matriarch = {name = "MATRIARCH", hp = 50, speed = 55, dmg = 2, r = 55, score = 500, xp = 20, phases = {{["hp-pct"] = 0.66, atk = "spawn-eggs"}, {["hp-pct"] = 0.33, atk = "void-beam"}}}, ["frost-tyrant"] = {name = "FROZEN TYRANT", hp = 100, speed = 35, dmg = 3, r = 70, score = 750, xp = 30, phases = {{["hp-pct"] = 0.75, atk = "ice-walls"}, {["hp-pct"] = 0.5, atk = "blizzard"}, {["hp-pct"] = 0.25, atk = "frost-nova"}}}}
local function boss_for_stage(stage)
  if (0 == (stage % 4)) then
    local bm = biome_data(stage)
    return bm.boss
  else
    return nil
  end
end
local function is_boss_stage_3f(stage)
  return (0 == (stage % 4))
end
local function clamp(v, lo, hi)
  if (v < lo) then
    return lo
  elseif (v > hi) then
    return hi
  else
    return v
  end
end
local function max0(v)
  if (v < 0) then
    return 0
  else
    return v
  end
end
local function dist2(ax, ay, bx, by)
  local dx = (ax - bx)
  local dy = (ay - by)
  return ((dx * dx) + (dy * dy))
end
local function emit(st, e)
  return table.insert(st.events, e)
end
local function new_state(meta_sp)
  return {phase = "title", t = 0, ["beat-t"] = 0, beat = 0, hitstop = 0, player = nil, enemies = {}, gems = {}, stage = 0, ["spawn-left"] = 0, ["spawn-timer"] = 0, breather = 0, level = 1, xp = 0, ["xp-need"] = 5, score = 0, combo = 0, ["combo-t"] = 0, offers = nil, events = {}, ["next-id"] = 1, ["meta-sp"] = (meta_sp or 0), ["sp-earned"] = 0, stats = {kills = 0, bosses = 0, ["bosses-killed"] = {}, ["gems-collected"] = 0, ["dash-count"] = 0, ["vamp-heal"] = 0, ["thorns-kills"] = 0, ["perfect-chain"] = 0, ["fast-stages"] = 0, ["dailies-completed"] = 0, comebacks = 0}, biome = "neon-city", hazard = "none", ["hazard-timer"] = 0, ["stage-start-time"] = 0, ["undmg-flags"] = true, ["skips-this-run"] = 0, ["score-mult"] = 1, ["xp-mult"] = 1, class = "dancer", achievements = {}}
end
local classes = {dancer = {name = "DANCER", desc = "Balanced rhythm fighter", hp = 3, speed = 300, dmg = 1, radius = 110, magnet = 130, ["beat-win"] = 0.115, passive = "none"}, brawler = {name = "BRAWLER", desc = "High damage, slow, tough", hp = 5, speed = 240, dmg = 2, radius = 130, magnet = 100, ["beat-win"] = 0.09, passive = "thorns1"}, phantom = {name = "PHANTOM", desc = "Fast, fragile, extended beat window", hp = 2, speed = 360, dmg = 1, radius = 95, magnet = 160, ["beat-win"] = 0.15, passive = "evasion"}, tank = {name = "TANK", desc = "Massive HP and magnet, very slow", hp = 6, speed = 200, dmg = 1, radius = 120, magnet = 200, ["beat-win"] = 0.08, passive = "shield"}}
local function new_player(st, class_id)
  local cls = (classes[class_id] or classes.dancer)
  local maxhp = clamp((cls.hp + math.floor((st["meta-sp"] / 5))), 3, 10)
  return {x = 0, y = 0, hp = maxhp, maxhp = maxhp, dmg = cls.dmg, radius = cls.radius, speed = cls.speed, magnet = cls.magnet, ["beat-win"] = cls["beat-win"], ["dash-cd"] = 0, ["dash-t"] = 0, ["dash-hits"] = nil, inv = 0, ["atk-anim"] = 0, ["hurt-t"] = 0, kx = 0, ky = 0, ["heal-buf"] = 0, passive = cls.passive, up = {power = 0, swift = 0, reach = 0, vitality = 0, magnet = 0, tempo = 0, thorns = 0, greed = 0, vamp = 0, dashdmg = 0, fury = 0, frost = 0, chain = 0, regen = 0, luck = 0, multikill = 0, timestop = 0, afterimage = 0}, moving = false}
end
local function begin_stage(st, n)
  st["stage"] = n
  st["spawn-left"] = (4 + (3 * n))
  st["spawn-timer"] = 0.8
  st["breather"] = 0
  st["biome"] = biome_for_stage(n)
  st["hazard"] = biome_data(n).hazard
  st["hazard-timer"] = 2.0
  st["stage-start-time"] = st.t
  return emit(st, {type = "stage", stage = n, biome = st.biome})
end
local function start_run(st, class_id)
  st["phase"] = "playing"
  st["player"] = new_player(st, (class_id or "dancer"))
  st["enemies"] = {}
  st["gems"] = {}
  st["level"] = 1
  st["xp"] = 0
  st["xp-need"] = 5
  st["score"] = 0
  st["combo"] = 0
  st["combo-t"] = 0
  st["t"] = 0
  st["beat-t"] = 0
  st["beat"] = 0
  st["hitstop"] = 0
  st["stats"]["kills"] = 0
  st["offers"] = nil
  st["score-mult"] = 1
  st["xp-mult"] = 1
  st["class"] = (class_id or "dancer")
  st["achievements"] = {}
  return begin_stage(st, 1)
end
local function daily_seed(year, month, day)
  return ((year * 10000) + (month * 100) + day)
end
local function daily_modifiers(seed)
  math.randomseed(seed)
  local mod_pool = {{id = "fast-enemies", name = "Swift Nightmare", desc = "Enemies 50% faster"}, {id = "big-enemies", name = "Colossal", desc = "Enemies 50% larger"}, {id = "fragile", name = "Glass Cannon", desc = "You take 2x damage"}, {id = "double-hp", name = "Endurance", desc = "Enemies have 2x HP"}, {id = "no-magnet", name = "Scattered", desc = "Gem range halved"}, {id = "double-score", name = "Score x2", desc = "2x score, half XP"}, {id = "rhythm-master", name = "Tight Beats", desc = "Beat window halved"}, {id = "extra-lives", name = "Encore", desc = "Start with +2 HP"}}
  local m1 = mod_pool[(math.floor((math.random() * #mod_pool)) + 1)]
  local m2 = mod_pool[(math.floor((math.random() * #mod_pool)) + 1)]
  return {m1, m2}
end
local function start_daily(st, class_id, year, month, day)
  start_run(st, class_id)
  st["daily-active"] = true
  local seed = daily_seed(year, month, day)
  local mods = daily_modifiers(seed)
  st["daily-mods"] = mods
  return st
end
local function hurt_enemy(st, e, dmg, kx, ky)
  e["hp"] = (e.hp - dmg)
  e["hurt-t"] = 0.12
  e["kx"] = (e.kx + kx)
  e["ky"] = (e.ky + ky)
  if (e.hp <= 0) then
    local p = st.player
    if ((e.special == "shield") and e["shield-hp"] and (e["shield-hp"] > 0)) then
      e["shield-hp"] = (e["shield-hp"] - dmg)
      e["hp"] = (e.hp + dmg)
      return nil
    else
      st["stats"]["kills"] = (st.stats.kills + 1)
      if e.boss then
        st["stats"]["bosses"] = (st.stats.bosses + 1)
        table.insert(st.stats["bosses-killed"], e.type)
      else
      end
      st["score"] = (st.score + (e.score * (1 + math.floor((st.combo / 5)))))
      table.insert(st.gems, {id = st["next-id"], x = e.x, y = e.y, v = (e.xp + p.up.greed)})
      st["next-id"] = (st["next-id"] + 1)
      if (p.up.vamp > 0) then
        p["heal-buf"] = (p["heal-buf"] + (0.5 * p.up.vamp))
        if ((p["heal-buf"] >= 1) and (p.hp < p.maxhp)) then
          p["heal-buf"] = (p["heal-buf"] - 1)
          p["hp"] = (p.hp + 1)
          st["stats"]["vamp-heal"] = (st.stats["vamp-heal"] + 1)
        else
        end
      else
      end
      if (e.special == "explode") then
        for _, oe in ipairs(st.enemies) do
          if ((oe ~= e) and not oe.dead and (dist2(oe.x, oe.y, e.x, e.y) < (60 * 60))) then
            hurt_enemy(st, oe, 2, 0, 0)
          else
          end
        end
      else
      end
      st["hitstop"] = math.max(st.hitstop, 0.05)
      emit(st, {type = "kill", x = e.x, y = e.y, ["boss?"] = (e.boss or false)})
      e["dead"] = true
      return nil
    end
  else
    return nil
  end
end
local function hurt_player(st, dmg, from_x, from_y)
  local p = st.player
  if (p.inv <= 0) then
    p["hp"] = (p.hp - dmg)
    p["inv"] = 0.8
    p["hurt-t"] = 0.3
    do
      local dx = (p.x - from_x)
      local dy = (p.y - from_y)
      local d = math.sqrt(((dx * dx) + (dy * dy)))
      if (d > 0) then
        p["kx"] = (p.kx + ((dx * 260) / d))
        p["ky"] = (p.ky + ((dy * 260) / d))
      else
      end
    end
    if (p.up.thorns > 0) then
      for _, e in ipairs(st.enemies) do
        if (not e.dead and (dist2(e.x, e.y, p.x, p.y) < ((e.r + 30) * (e.r + 30)))) then
          hurt_enemy(st, e, p.up.thorns, ((e.x - p.x) * 3), ((e.y - p.y) * 3))
        else
        end
      end
    else
    end
    st["hitstop"] = math.max(st.hitstop, 0.09)
    if (p.hp <= 0) then
      p["hp"] = 0
      st["phase"] = "dead"
      st["sp-earned"] = ((st.stage * 2) + st.level)
      return emit(st, {type = "death"})
    else
      return emit(st, {type = "hurt-player"})
    end
  else
    return nil
  end
end
local function spawn_pos(st)
  local x = (ARENA_W - 20)
  local y = 0
  local found = false
  for _ = 1, 12 do
    if not found then
      local nx = (((math.random() * 2) - 1) * (ARENA_W - 20))
      local ny = (((math.random() * 2) - 1) * (ARENA_H - 20))
      if (dist2(nx, ny, st.player.x, st.player.y) > (150 * 150)) then
        x = nx
        y = ny
        found = true
      else
      end
    else
    end
  end
  return x, y
end
local function build_pool(stage)
  local bm = biome_data(stage)
  local pool = {}
  for k, v in pairs(bm["enemy-pool"]) do
    table.insert(pool, {tostring(k), v})
  end
  return pool
end
local function roll_enemy_kind(pool)
  local total = 0
  for _, w in ipairs(pool) do
    total = (total + w[2])
  end
  local pick = math.random(total)
  local kind = pool[1][1]
  local chosen = false
  for _, w in ipairs(pool) do
    if not chosen then
      pick = (pick - w[2])
      if (pick <= 0) then
        kind = w[1]
        chosen = true
      else
      end
    else
    end
  end
  return kind
end
local function spawn_enemy(st)
  if is_boss_stage_3f(st.stage) then
    return __fnl_global__spawn_2dboss(st)
  else
    local pool = build_pool(st.stage)
    local kind = roll_enemy_kind(pool)
    local base = enemy_types[kind]
    local x, y = spawn_pos(st)
    local e = {id = st["next-id"], type = kind, x = x, y = y, hp = (base.hp + math.floor((st.stage / 2))), speed = base.speed, dmg = base.dmg, r = base.r, score = base.score, xp = base.xp, kx = 0, ky = 0, ["hurt-t"] = 0, special = base.special, boss = false}
    if (base.special == "shield") then
      e["shield-hp"] = 4
    else
    end
    table.insert(st.enemies, e)
    st["next-id"] = (st["next-id"] + 1)
    return nil
  end
end
local function spawn_boss(st)
  local boss_id = boss_for_stage(st.stage)
  local base = boss_types[boss_id]
  local x, y = spawn_pos(st)
  table.insert(st.enemies, {id = st["next-id"], type = boss_id, x = x, y = y, hp = base.hp, speed = base.speed, dmg = base.dmg, r = base.r, score = base.score, xp = base.xp, kx = 0, ky = 0, ["hurt-t"] = 0, boss = true, ["boss-phase"] = 1, ["boss-atk-t"] = 3.0, special = base.special, phases = base.phases, maxhp = base.hp})
  st["next-id"] = (st["next-id"] + 1)
  return emit(st, {type = "boss-spawn", x = x, y = y})
end
local function tick_beat(st, dt)
  st["t"] = (st.t + dt)
  st["beat-t"] = (st["beat-t"] + dt)
  if (st["beat-t"] >= BEAT) then
    st["beat-t"] = (st["beat-t"] - BEAT)
    st["beat"] = (st.beat + 1)
    return nil
  else
    return nil
  end
end
local function tick_player(st, dt, inp)
  local p = st.player
  p["dash-cd"] = max0((p["dash-cd"] - dt))
  p["inv"] = max0((p.inv - dt))
  p["atk-anim"] = max0((p["atk-anim"] - dt))
  p["hurt-t"] = max0((p["hurt-t"] - dt))
  st["combo-t"] = (st["combo-t"] - dt)
  if (st["combo-t"] <= 0) then
    st["combo"] = 0
  else
  end
  if (inp.dash and (p["dash-cd"] <= 0)) then
    p["dash-t"] = 0.13
    p["dash-cd"] = 0.7
    p["inv"] = math.max(p.inv, 0.2)
    p["dash-hits"] = {}
    emit(st, {type = "dash"})
  else
  end
  local speed = (p.speed * (1 + (0.12 * p.up.swift)))
  if (p["dash-t"] > 0) then
    p["dash-t"] = (p["dash-t"] - dt)
    speed = (speed * 3.2)
  else
  end
  local mx = (inp.mx or 0)
  local my = (inp.my or 0)
  p["x"] = clamp((p.x + (((mx * speed) + p.kx) * dt)), ( - ARENA_W), ARENA_W)
  p["y"] = clamp((p.y + (((my * speed) + p.ky) * dt)), ( - ARENA_H), ARENA_H)
  p["kx"] = (p.kx * math.exp((-8 * dt)))
  p["ky"] = (p.ky * math.exp((-8 * dt)))
  p["moving"] = ((mx ~= 0) or (my ~= 0))
  if ((p["dash-t"] > 0) and (p.up.dashdmg > 0)) then
    local hits = p["dash-hits"]
    for _, e in ipairs(st.enemies) do
      if (not e.dead and not hits[e.id] and (dist2(e.x, e.y, p.x, p.y) < ((e.r + 26) * (e.r + 26)))) then
        hits[e.id] = true
        hurt_enemy(st, e, (p.dmg + p.up.power), ((e.x - p.x) * 4), ((e.y - p.y) * 4))
      else
      end
    end
    return nil
  else
    return nil
  end
end
local function do_attack(st)
  local p = st.player
  local off = math.min(st["beat-t"], (BEAT - st["beat-t"]))
  local win = (p["beat-win"] * (1 + (0.33 * p.up.tempo)))
  local on_beat = (off <= win)
  if on_beat then
    st["combo"] = (st.combo + 1)
    st["combo-t"] = 2.4
    emit(st, {type = "onbeat", combo = st.combo})
  else
    st["combo"] = 0
    emit(st, {type = "offbeat"})
  end
  p["atk-anim"] = 0.28
  local dmg = (p.dmg + p.up.power)
  if not on_beat then
    dmg = math.max(1, math.floor((dmg / 2)))
  else
  end
  local rad = (p.radius * (1 + (0.18 * p.up.reach)))
  for _, e in ipairs(st.enemies) do
    if (not e.dead and (dist2(e.x, e.y, p.x, p.y) < ((rad + e.r) * (rad + e.r)))) then
      local dx = (e.x - p.x)
      local dy = (e.y - p.y)
      local d = math.sqrt(((dx * dx) + (dy * dy)))
      local k
      if (d > 0) then
        k = (420 / d)
      else
        k = 420
      end
      hurt_enemy(st, e, dmg, (dx * k), (dy * k))
    else
    end
  end
  return emit(st, {type = "attack", x = p.x, y = p.y, on = on_beat})
end
local function step_enemies(st, dt)
  local p = st.player
  local running = true
  for _, e in ipairs(st.enemies) do
    if (running and not e.dead) then
      e["hurt-t"] = max0((e["hurt-t"] - dt))
      local dx = (p.x - e.x)
      local dy = (p.y - e.y)
      local d = math.sqrt(((dx * dx) + (dy * dy)))
      local es = (e.speed * (1 + (0.03 * st.stage)))
      local vx = 0
      local vy = 0
      if (d > 1) then
        vx = ((dx * es) / d)
        vy = ((dy * es) / d)
      else
      end
      for _0, o in ipairs(st.enemies) do
        if ((o ~= e) and not o.dead) then
          local ox = (e.x - o.x)
          local oy = (e.y - o.y)
          local od = math.sqrt(((ox * ox) + (oy * oy)))
          local min_d = (e.r + o.r)
          if ((od > 0) and (od < min_d)) then
            vx = (vx + ((ox * (min_d - od) * 6) / od))
            vy = (vy + ((oy * (min_d - od) * 6) / od))
          else
          end
        else
        end
      end
      e["x"] = clamp((e.x + ((vx + e.kx) * dt)), ( - ARENA_W), ARENA_W)
      e["y"] = clamp((e.y + ((vy + e.ky) * dt)), ( - ARENA_H), ARENA_H)
      e["kx"] = (e.kx * math.exp((-6 * dt)))
      e["ky"] = (e.ky * math.exp((-6 * dt)))
      if (e.special == "heal-aura") then
        for _0, a in ipairs(st.enemies) do
          if ((a ~= e) and not a.dead and (dist2(a.x, a.y, e.x, e.y) < (120 * 120))) then
            if ((e["heal-cd"] or 0) < 0) then
              a["hp"] = math.min((a.hp + 1), a.maxhp)
              e["heal-cd"] = 2.0
            else
            end
          else
          end
        end
      else
      end
      if e["heal-cd"] then
        e["heal-cd"] = (e["heal-cd"] - dt)
      else
      end
      if e.boss then
        __fnl_global__step_2dboss(st, e, dt)
      else
      end
      if (d < (e.r + 20)) then
        hurt_player(st, e.dmg, e.x, e.y)
        if (st.phase ~= "playing") then
          running = false
        else
        end
      else
      end
    else
    end
  end
  return nil
end
local PI = 3.14159265358979
local boss_atk_fns
local function _43_(st, e, p)
  emit(st, {type = "boss-laser", x = e.x, y = e.y})
  if (dist2(p.x, p.y, e.x, e.y) < (200 * 200)) then
    return hurt_player(st, 1, e.x, e.y)
  else
    return nil
  end
end
local function _45_(st, e, p)
  emit(st, {type = "boss-spawn", count = 3})
  for _ = 1, 3 do
    local angle = (math.random() * (2 * PI))
    local dist = 150
    table.insert(st.enemies, {id = st["next-id"], type = "drone", x = (e.x + (math.cos(angle) * dist)), y = (e.y + (math.sin(angle) * dist)), hp = 2, speed = 150, dmg = 1, r = 26, score = 5, xp = 0, kx = 0, ky = 0, ["hurt-t"] = 0, special = nil, boss = false})
    st["next-id"] = (st["next-id"] + 1)
  end
  return nil
end
local function _46_(st, e, p)
  e["charge-t"] = 0.5
  return emit(st, {type = "boss-charge", x = p.x, y = p.y})
end
local function _47_(st, e, p)
  emit(st, {type = "boss-spawn", count = 4})
  for _ = 1, 4 do
    local angle = (math.random() * (2 * PI))
    local dist = 100
    table.insert(st.enemies, {id = st["next-id"], type = "rusher", x = (e.x + (math.cos(angle) * dist)), y = (e.y + (math.sin(angle) * dist)), hp = 2, speed = 250, dmg = 1, r = 22, score = 10, xp = 0, kx = 0, ky = 0, ["hurt-t"] = 0, special = nil, boss = false})
    st["next-id"] = (st["next-id"] + 1)
  end
  return nil
end
local function _48_(st, e, p)
  emit(st, {type = "boss-beam", x = e.x, y = e.y})
  if (dist2(p.x, p.y, e.x, e.y) < (250 * 250)) then
    return hurt_player(st, 2, e.x, e.y)
  else
    return nil
  end
end
local function _50_(st, e, p)
  emit(st, {type = "boss-wall", dir = "h"})
  return emit(st, {type = "boss-wall", dir = "v"})
end
local function _51_(st, e, p)
  emit(st, {type = "boss-aoe"})
  if (dist2(p.x, p.y, e.x, e.y) < (180 * 180)) then
    return hurt_player(st, 1, e.x, e.y)
  else
    return nil
  end
end
local function _53_(st, e, p)
  emit(st, {type = "boss-nova"})
  if (dist2(p.x, p.y, e.x, e.y) < (300 * 300)) then
    return hurt_player(st, 3, e.x, e.y)
  else
    return nil
  end
end
boss_atk_fns = {["laser-sweep"] = _43_, ["drone-swarm"] = _45_, charge = _46_, ["spawn-eggs"] = _47_, ["void-beam"] = _48_, ["ice-walls"] = _50_, blizzard = _51_, ["frost-nova"] = _53_}
local function step_boss(st, e, dt)
  local p = st.player
  local phases = e.phases
  local hp_pct = (e.hp / e.maxhp)
  local phase_idx = 1
  for i, phase in ipairs(phases) do
    if (hp_pct <= phase["hp-pct"]) then
      phase_idx = i
    else
    end
  end
  e["boss-phase"] = phase_idx
  e["boss-atk-t"] = ((e["boss-atk-t"] or 3.0) - dt)
  if (e["boss-atk-t"] <= 0) then
    e["boss-atk-t"] = 3.0
    local phase = phases[phase_idx]
    if phase then
      local atk_fn = boss_atk_fns[phase.atk]
      if atk_fn then
        return atk_fn(st, e, p)
      else
        return nil
      end
    else
      return nil
    end
  else
    return nil
  end
end
local function step_gems(st, dt)
  local p = st.player
  for _, g in ipairs(st.gems) do
    if not g.got then
      local dx = (p.x - g.x)
      local dy = (p.y - g.y)
      local d = math.sqrt(((dx * dx) + (dy * dy)))
      if ((d < p.magnet) and (d > 1)) then
        g["x"] = (g.x + ((dx * 520 * dt) / d))
        g["y"] = (g.y + ((dy * 520 * dt) / d))
      else
      end
      if (d < 28) then
        g["got"] = true
        st["xp"] = (st.xp + g.v)
        st["score"] = (st.score + 2)
        emit(st, {type = "pickup"})
      else
      end
    else
    end
  end
  return nil
end
local function compact(arr, flag)
  local live = {}
  for _, e in ipairs(arr) do
    if not e[flag] then
      table.insert(live, e)
    else
    end
  end
  return live
end
local function maybe_level_up(st)
  if (st.xp >= st["xp-need"]) then
    st["xp"] = (st.xp - st["xp-need"])
    st["level"] = (st.level + 1)
    st["xp-need"] = (5 + ((st.level - 1) * 3))
    st["phase"] = "draft"
    st["offers"] = upgrades.roll(st.player.up)
    return emit(st, {type = "levelup", level = st.level})
  else
    return nil
  end
end
local function stage_flow(st, dt)
  if (st["spawn-left"] > 0) then
    st["spawn-timer"] = (st["spawn-timer"] - dt)
    if (st["spawn-timer"] <= 0) then
      st["spawn-timer"] = math.max(0.35, (1.5 - (0.08 * st.stage)))
      st["spawn-left"] = (st["spawn-left"] - 1)
      return spawn_enemy(st)
    else
      return nil
    end
  elseif (#st.enemies == 0) then
    if (((st.t - st["stage-start-time"]) < 15) and (st.stage > 1)) then
      st["stats"]["fast-stages"] = ((st.stats["fast-stages"] or 0) + 1)
    else
    end
    st["breather"] = (st.breather + dt)
    if (st.breather >= 1.2) then
      st["score"] = (st.score + (100 * st.stage))
      return begin_stage(st, (st.stage + 1))
    else
      return nil
    end
  else
    return nil
  end
end
local hazard_types = {none = {name = "none", dmg = 0}, spikes = {name = "spikes", dmg = 1, interval = 2.0}, portals = {name = "portals", dmg = 0, teleport = true}, walls = {name = "walls", dmg = 1, knockback = 300}}
local function check_hazard(st, dt)
  if (st.hazard ~= "none") then
    st["hazard-timer"] = (st["hazard-timer"] - dt)
    if (st["hazard-timer"] <= 0) then
      st["hazard-timer"] = (hazard_types(st.hazard).interval or 2.0)
      local p = st.player
      local hd = hazard_types(st.hazard)
      if (hd.dmg and (hd.dmg > 0)) then
        hurt_player(st, hd.dmg, p.x, p.y)
      else
      end
      if hd.teleport then
        local nx, ny = spawn_pos(st)
        p["x"] = nx
        p["y"] = ny
      else
      end
      if hd.knockback then
        p["kx"] = (p.kx + ((math.random() - 0.5) * hd.knockback))
        p["ky"] = (p.ky + ((math.random() - 0.5) * hd.knockback))
        return nil
      else
        return nil
      end
    else
      return nil
    end
  else
    return nil
  end
end
local achievements
local function _73_(st)
  return (st.stats.kills > 0)
end
local function _74_(st)
  return (st.combo >= 10)
end
local function _75_(st)
  return (st.stage >= 5)
end
local function _76_(st)
  return (st.stage >= 10)
end
local function _77_(st)
  return (st.stats.bosses > 0)
end
local function _78_(st)
  return (#st.stats["bosses-killed"] == 4)
end
local function _79_(st)
  return (st.stats["fast-stages"] > 0)
end
local function _80_(st)
  return (st.player.up.power >= 6)
end
local function _81_(st)
  return (st.stats["vamp-heal"] >= 10)
end
local function _82_(st)
  return (st.stats["gems-collected"] >= 100)
end
local function _83_(st)
  return (st.stats["dailies-completed"] > 0)
end
local function _84_(st)
  return (st.stage >= 5)
end
local function _85_(st)
  return (st.stage >= 9)
end
local function _86_(st)
  return (st.stage >= 13)
end
local function _87_(st)
  return (st.level >= 10)
end
local function _88_(st)
  return (st.score >= 1000)
end
local function _89_(st)
  return (st.score >= 10000)
end
local function _90_(st)
  return (st.stats["dash-count"] >= 50)
end
local function _91_(st)
  return (st.stats["perfect-chain"] >= 20)
end
local function _92_(st)
  return (st.stats["thorns-kills"] >= 5)
end
local function _93_(st)
  return (st.t >= 300)
end
local function _94_(st)
  local n = 0
  for k, v in pairs(st.player.up) do
    if (v >= 5) then
      n = (n + 1)
    else
    end
  end
  return (n >= 5)
end
local function _96_(st)
  return ((st.stage >= 4) and (st["skips-this-run"] == 0))
end
local function _97_(st)
  return (st.stats.comebacks > 0)
end
achievements = {{id = "first-blood", name = "First Blood", desc = "Kill an enemy", fn = _73_}, {id = "combo-10", name = "On Fire", desc = "10x combo", fn = _74_}, {id = "stage-5", name = "Touring", desc = "Reach stage 5", fn = _75_}, {id = "stage-10", name = "Headliner", desc = "Reach stage 10", fn = _76_}, {id = "boss-slayer", name = "Boss Slayer", desc = "Defeat a boss", fn = _77_}, {id = "all-bosses", name = "Headliner Supreme", desc = "Defeat all 4 bosses", fn = _78_}, {id = "speedrun", name = "Speed Demon", desc = "Clear stage 1 fast", fn = _79_}, {id = "max-power", name = "Overpowered", desc = "Max POWER MOVE", fn = _80_}, {id = "vampire", name = "Vampire Lord", desc = "Heal 10 HP from kills", fn = _81_}, {id = "collector", name = "Gem Collector", desc = "Collect 100 gems", fn = _82_}, {id = "daily", name = "Daily Grind", desc = "Complete a daily", fn = _83_}, {id = "biome-2", name = "Desert Walker", desc = "Reach Red Desert", fn = _84_}, {id = "biome-3", name = "Void Diver", desc = "Reach Void Depths", fn = _85_}, {id = "biome-4", name = "Frost Born", desc = "Reach Frozen Core", fn = _86_}, {id = "level-10", name = "Veteran", desc = "Reach level 10", fn = _87_}, {id = "score-1000", name = "High Scorer", desc = "Score 1000", fn = _88_}, {id = "score-10000", name = "Score Master", desc = "Score 10000", fn = _89_}, {id = "dash-master", name = "Dash Master", desc = "Dash 50 times", fn = _90_}, {id = "perfect-beat", name = "Perfect Beat", desc = "20 on-beat in a row", fn = _91_}, {id = "thorns-revenge", name = "Thorns Revenge", desc = "5 thorn kills", fn = _92_}, {id = "survivor", name = "Survivor", desc = "Survive 5 minutes", fn = _93_}, {id = "maxed-build", name = "Fully Loaded", desc = "5 maxed upgrades", fn = _94_}, {id = "no-upgrade", name = "Purist", desc = "3 stages no upgrades", fn = _96_}, {id = "comeback", name = "Comeback Kid", desc = "Survive at 1 HP", fn = _97_}}
local function check_achievements(st)
  for _, ach in ipairs(achievements) do
    if not st.achievements[ach.id] then
      if ach.fn(st) then
        st["achievements"][ach.id] = true
        emit(st, {type = "achievement", id = ach.id, name = ach.name})
      else
      end
    else
    end
  end
  return nil
end
local function step_playing(st, dt, inp)
  tick_beat(st, dt)
  tick_player(st, dt, inp)
  if inp.attack then
    do_attack(st)
  else
  end
  step_enemies(st, dt)
  if (st.phase == "playing") then
    step_gems(st, dt)
    check_hazard(st, dt)
    check_achievements(st)
    st["enemies"] = compact(st.enemies, "dead")
    st["gems"] = compact(st.gems, "got")
    if not maybe_level_up(st) then
      stage_flow(st, dt)
    else
    end
  else
  end
  return st.events
end
local function step(st, dt, inp)
  st["events"] = {}
  if (st.phase ~= "playing") then
    return st.events
  elseif (st.hitstop > 0) then
    st["hitstop"] = (st.hitstop - dt)
    return st.events
  else
    return step_playing(st, dt, inp)
  end
end
local function choose_upgrade(st, idx)
  if ((st.phase == "draft") and st.offers and st.offers[idx]) then
    upgrades.apply(st.player, st.offers[idx])
    st["offers"] = nil
    st["phase"] = "playing"
    return true
  else
    return false
  end
end
local function skip_upgrade(st)
  if (st.phase == "draft") then
    st["offers"] = nil
    st["phase"] = "playing"
    st["skips-this-run"] = (st["skips-this-run"] + 1)
    return nil
  else
    return nil
  end
end
return {bpm = BPM, beat = BEAT, ["arena-w"] = ARENA_W, ["arena-h"] = ARENA_H, ["enemy-types"] = enemy_types, ["boss-types"] = boss_types, biomes = biomes, classes = classes, ["hazard-types"] = hazard_types, achievements = achievements, new_state = new_state, start_run = start_run, start_daily = start_daily, step = step, choose_upgrade = choose_upgrade, skip_upgrade = skip_upgrade, biome_for_stage = biome_for_stage, biome_data = biome_data, is_boss_stage = is_boss_stage_3f, boss_for_stage = boss_for_stage, daily_seed = daily_seed, daily_modifiers = daily_modifiers}
