local upgrades = require("main.upgrades")
local BPM = 132
local BEAT = (60 / BPM)
local ARENA_W = 430
local ARENA_H = 245
local enemy_types = {drone = {hp = 2, speed = 120, dmg = 1, r = 26, score = 10, xp = 1}, rusher = {hp = 1, speed = 225, dmg = 1, r = 22, score = 15, xp = 1}, brute = {hp = 6, speed = 85, dmg = 2, r = 34, score = 30, xp = 2}}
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
  return {phase = "title", t = 0, ["beat-t"] = 0, beat = 0, hitstop = 0, player = nil, enemies = {}, gems = {}, stage = 0, ["spawn-left"] = 0, ["spawn-timer"] = 0, breather = 0, level = 1, xp = 0, ["xp-need"] = 5, score = 0, combo = 0, ["combo-t"] = 0, offers = nil, events = {}, ["next-id"] = 1, ["meta-sp"] = (meta_sp or 0), ["sp-earned"] = 0, stats = {kills = 0}}
end
local function new_player(st)
  local maxhp = clamp((3 + math.floor((st["meta-sp"] / 5))), 3, 8)
  return {x = 0, y = 0, hp = maxhp, maxhp = maxhp, dmg = 1, radius = 110, speed = 300, magnet = 130, ["beat-win"] = 0.115, ["dash-cd"] = 0, ["dash-t"] = 0, ["dash-hits"] = nil, inv = 0, ["atk-anim"] = 0, ["hurt-t"] = 0, kx = 0, ky = 0, ["heal-buf"] = 0, up = {power = 0, swift = 0, reach = 0, vitality = 0, magnet = 0, tempo = 0, thorns = 0, greed = 0, vamp = 0, dashdmg = 0}, moving = false}
end
local function begin_stage(st, n)
  st["stage"] = n
  st["spawn-left"] = (4 + (3 * n))
  st["spawn-timer"] = 0.8
  st["breather"] = 0
  return emit(st, {type = "stage", stage = n})
end
local function start_run(st)
  st["phase"] = "playing"
  st["player"] = new_player(st)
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
  return begin_stage(st, 1)
end
local function hurt_enemy(st, e, dmg, kx, ky)
  e["hp"] = (e.hp - dmg)
  e["hurt-t"] = 0.12
  e["kx"] = (e.kx + kx)
  e["ky"] = (e.ky + ky)
  if (e.hp <= 0) then
    local p = st.player
    st["stats"]["kills"] = (st.stats.kills + 1)
    st["score"] = (st.score + (e.score * (1 + math.floor((st.combo / 5)))))
    table.insert(st.gems, {id = st["next-id"], x = e.x, y = e.y, v = (e.xp + p.up.greed)})
    st["next-id"] = (st["next-id"] + 1)
    if (p.up.vamp > 0) then
      p["heal-buf"] = (p["heal-buf"] + (0.5 * p.up.vamp))
      if ((p["heal-buf"] >= 1) and (p.hp < p.maxhp)) then
        p["heal-buf"] = (p["heal-buf"] - 1)
        p["hp"] = (p.hp + 1)
      else
      end
    else
    end
    st["hitstop"] = math.max(st.hitstop, 0.05)
    emit(st, {type = "kill", x = e.x, y = e.y})
    e["dead"] = true
    return nil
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
local function spawn_enemy(st)
  local pool = {{"drone", 5}}
  if (st.stage >= 2) then
    table.insert(pool, {"rusher", 3})
  else
  end
  if (st.stage >= 3) then
    table.insert(pool, {"brute", 2})
  else
  end
  local total = 0
  for _, w in ipairs(pool) do
    total = (total + w[2])
  end
  local kind = pool[1][1]
  local pick = math.random(total)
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
  local base = enemy_types[kind]
  local x, y = spawn_pos(st)
  table.insert(st.enemies, {id = st["next-id"], type = kind, x = x, y = y, hp = (base.hp + math.floor((st.stage / 2))), speed = base.speed, dmg = base.dmg, r = base.r, score = base.score, xp = base.xp, kx = 0, ky = 0, ["hurt-t"] = 0})
  st["next-id"] = (st["next-id"] + 1)
  return nil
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
return {bpm = BPM, beat = BEAT, ["arena-w"] = ARENA_W, ["arena-h"] = ARENA_H, ["enemy-types"] = enemy_types, new_state = new_state, start_run = start_run, step = step, choose_upgrade = choose_upgrade}
