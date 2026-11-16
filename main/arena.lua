local TILE = 28
local GRID_W = 32
local GRID_H = 18
local ARENA_W = (GRID_W * TILE * 0.5)
local ARENA_H = (GRID_H * TILE * 0.5)
local RIVER_Y = 8.5
local BRIDGES = {{col = 8, row = 8.5}, {col = 24, row = 8.5}}
local ELIXIR_TICK = 2.8
local ELIXIR_CAP = 10.0
local ELIXIR_START = 5.0
local AGGRO_RANGE = 4.0
local SPAWN_DURATION = 0.4
local cards = {ballet = {name = "Ballet Dancer", cost = 3, archetype = "troop", hp = 80, dmg = 14, speed = 70, range = 1.2, ["hit-speed"] = 1.0, target = "ground", r = 12, score = 30, desc = "Balanced melee fighter"}, breakdance = {name = "Breakdancer", cost = 4, archetype = "troop", hp = 120, dmg = 18, speed = 60, range = 1.5, ["hit-speed"] = 1.3, target = "ground", r = 14, score = 40, splash = 2.5, desc = "Spins with splash damage"}, tap = {name = "Tap Dancer", cost = 2, archetype = "troop", hp = 40, dmg = 8, speed = 110, range = 1.0, ["hit-speed"] = 0.6, target = "ground", r = 8, score = 20, desc = "Fast, cheap, fragile"}, salsa = {name = "Salsa Dancer", cost = 4, archetype = "troop", hp = 60, dmg = 16, speed = 65, range = 4.0, ["hit-speed"] = 1.0, target = "all", r = 10, score = 40, projectile = true, desc = "Ranged attacker"}, tango = {name = "Tango Dancer", cost = 5, archetype = "troop", hp = 200, dmg = 22, speed = 45, range = 1.3, ["hit-speed"] = 1.4, target = "ground", r = 16, score = 50, desc = "High HP tank"}, hiphop = {name = "Hip Hop Crew", cost = 5, archetype = "troop", hp = 90, dmg = 25, speed = 55, range = 1.5, ["hit-speed"] = 1.2, target = "ground", r = 14, score = 50, splash = 3.0, desc = "Area splash damage"}, pole = {name = "Pole Dancer", cost = 4, archetype = "troop", hp = 100, dmg = 30, speed = 90, range = 1.2, ["hit-speed"] = 1.0, target = "buildings", r = 12, score = 40, desc = "Targets buildings, very fast"}, ballerina = {name = "Ballerina", cost = 3, archetype = "troop", hp = 50, dmg = 10, speed = 80, range = 3.5, ["hit-speed"] = 0.8, target = "all", r = 9, score = 30, projectile = true, desc = "Flying ranged unit"}, speaker = {name = "Speaker Tower", cost = 4, archetype = "building", hp = 150, dmg = 12, speed = 0, range = 5.0, ["hit-speed"] = 1.0, target = "all", r = 16, score = 40, projectile = true, desc = "Shoots at enemies in range"}, floor = {name = "Dance Floor", cost = 3, archetype = "building", hp = 120, dmg = 0, speed = 0, range = 3.0, ["hit-speed"] = 0, target = "none", r = 14, score = 30, buff = "speed", ["buff-amount"] = 0.3, desc = "Buffs nearby friendly speed"}, firehoop = {name = "Fire Hoop", cost = 4, archetype = "spell", dmg = 80, splash = 3.0, desc = "Area damage on placement"}, rhythm = {name = "Rhythm Wave", cost = 3, archetype = "spell", heal = 50, splash = 3.5, desc = "Heals friendly units in area"}}
local deck_order = {"ballet", "breakdance", "tap", "salsa", "tango", "hiphop", "ballerina", "firehoop"}
local tower_types = {king = {name = "King Tower", hp = 2000, dmg = 50, range = 5.0, ["hit-speed"] = 1.0, r = 20, score = 100, projectile = true}, princess = {name = "Princess Tower", hp = 1200, dmg = 30, range = 5.5, ["hit-speed"] = 0.8, r = 16, score = 50, projectile = true}}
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
local function dist(ax, ay, bx, by)
  local dx = (ax - bx)
  local dy = (ay - by)
  return math.sqrt(((dx * dx) + (dy * dy)))
end
local function dist2(ax, ay, bx, by)
  local dx = (ax - bx)
  local dy = (ay - by)
  return ((dx * dx) + (dy * dy))
end
local function emit(st, e)
  return table.insert(st.events, e)
end
local function grid__3eworld(col, row)
  return ((col - ((GRID_W - 1) / 2)) * TILE), ((((GRID_H - 1) / 2) - row) * TILE)
end
local function world__3egrid(x, y)
  return (x / TILE), (( - y) / TILE)
end
local function side_of(row)
  if (row > RIVER_Y) then
    return "bottom"
  else
    return "top"
  end
end
local function enemy_team_of(unit)
  if (unit.team == "bottom") then
    return "top"
  else
    return "bottom"
  end
end
local function append_tables(a, b)
  local out = {}
  for _, v in ipairs((a or {})) do
    table.insert(out, v)
  end
  for _, v in ipairs((b or {})) do
    table.insert(out, v)
  end
  return out
end
local function new_state()
  return {phase = "title", mode = nil, t = 0, elixir = ELIXIR_START, ["elixir-timer"] = 0, hand = {}, queue = {}, ["deck-order"] = deck_order, units = {}, towers = {}, projectiles = {}, effects = {}, selected = nil, ["deploy-team"] = "bottom", ["speed-mult"] = 1.0, ["dmg-mult"] = 1.0, ["hp-mult"] = 1.0, events = {}, ["next-id"] = 1, winner = nil, score = {player = 0, enemy = 0}, ["kill-count"] = 0, ["deploy-count"] = 0, ["auto-spawn"] = false, ["double-elixir"] = false, ["god-mode"] = false, paused = false}
end
local function build_hand(st)
  local hand = {}
  local queue = {}
  for i, card_id in ipairs(deck_order) do
    if (i <= 4) then
      table.insert(hand, card_id)
    else
      table.insert(queue, card_id)
    end
  end
  st["hand"] = hand
  st["queue"] = queue
  return nil
end
local function play_card(st, idx)
  local hand = st.hand
  local card_id = hand[idx]
  if card_id then
    local card = cards[card_id]
    if (card and (st.elixir >= card.cost)) then
      st["elixir"] = (st.elixir - card.cost)
      local queue = st.queue
      if (#queue > 0) then
        hand[idx] = queue[1]
        table.remove(queue, 1)
      else
      end
      table.insert(queue, card_id)
      st["hand"] = hand
      st["queue"] = queue
      return card_id
    else
      return nil
    end
  else
    return nil
  end
end
local function build_towers(st)
  local id = 0
  local towers = {}
  for _, t in ipairs({{type = "king", col = 16, row = 15}, {type = "princess", col = 5, row = 13}, {type = "princess", col = 27, row = 13}}) do
    local tt = tower_types[t.type]
    local wx, wy = grid__3eworld(t.col, t.row)
    table.insert(towers, {id = id, team = "bottom", type = t.type, col = t.col, row = t.row, x = wx, y = wy, hp = (tt.hp * st["hp-mult"]), maxhp = (tt.hp * st["hp-mult"]), dmg = (tt.dmg * st["dmg-mult"]), range = tt.range, ["hit-speed"] = tt["hit-speed"], r = tt.r, score = tt.score, projectile = tt.projectile, alive = true, ["target-id"] = nil, ["atk-timer"] = 0})
    id = (id + 1)
  end
  for _, t in ipairs({{type = "king", col = 16, row = 2}, {type = "princess", col = 5, row = 4}, {type = "princess", col = 27, row = 4}}) do
    local tt = tower_types[t.type]
    local wx, wy = grid__3eworld(t.col, t.row)
    table.insert(towers, {id = id, team = "top", type = t.type, col = t.col, row = t.row, x = wx, y = wy, hp = (tt.hp * st["hp-mult"]), maxhp = (tt.hp * st["hp-mult"]), dmg = (tt.dmg * st["dmg-mult"]), range = tt.range, ["hit-speed"] = tt["hit-speed"], r = tt.r, score = tt.score, projectile = tt.projectile, alive = true, ["target-id"] = nil, ["atk-timer"] = 0})
    id = (id + 1)
  end
  st["towers"] = towers
  st["next-id"] = id
  return nil
end
local function apply_damage(st, target, dmg, source)
  if (target and not target.dead) then
    target["hp"] = (target.hp - dmg)
    target["hurt-t"] = 0.12
    if (source and (source ~= 0)) then
      target["kx"] = ((target.kx or 0) + ((target.x - source.x) * 0.5))
      target["ky"] = ((target.ky or 0) + ((target.y - source.y) * 0.5))
    else
    end
    if (target.hp <= 0) then
      target["hp"] = 0
      target["dead"] = true
      local _10_
      if target.alive then
        _10_ = false
      else
        _10_ = nil
      end
      target["alive"] = _10_
      st["kill-count"] = (st["kill-count"] + 1)
      if (source and target.score) then
        if (target.team == "bottom") then
          st["score"]["enemy"] = (st.score.enemy + target.score)
        else
          st["score"]["player"] = (st.score.player + target.score)
        end
      else
      end
      return emit(st, {type = "kill", id = target.id, team = target.team, x = target.x, y = target.y, card = (target.card or target.type)})
    else
      return nil
    end
  else
    return nil
  end
end
local function splash_damage(st, wx, wy, radius, dmg, team)
  local r2 = (radius * radius * TILE * TILE)
  for _, u in ipairs(st.units) do
    if (not u.dead and ((team == nil) or (u.team ~= team))) then
      if (dist2(u.x, u.y, wx, wy) < r2) then
        apply_damage(st, u, dmg, 0)
      else
      end
    else
    end
  end
  for _, t in ipairs(st.towers) do
    if (t.alive and ((team == nil) or (t.team ~= team))) then
      if (dist2(t.x, t.y, wx, wy) < r2) then
        apply_damage(st, t, dmg, 0)
      else
      end
    else
    end
  end
  return nil
end
local function heal_area(st, wx, wy, radius, amount)
  local r2 = (radius * radius * TILE * TILE)
  for _, u in ipairs(st.units) do
    if (not u.dead and (u.team == "bottom")) then
      if (dist2(u.x, u.y, wx, wy) < r2) then
        u["hp"] = math.min((u.hp + amount), u.maxhp)
      else
      end
    else
    end
  end
  return nil
end
local function deploy_unit(st, card_id, wx, wy, team)
  local card = cards[card_id]
  if (card and (card.archetype == "troop")) then
    local col, row = world__3egrid(wx, wy)
    local unit = {id = st["next-id"], card = card_id, team = team, x = wx, y = wy, col = col, row = row, hp = (card.hp * st["hp-mult"]), maxhp = (card.hp * st["hp-mult"]), dmg = (card.dmg * st["dmg-mult"]), speed = card.speed, range = card.range, ["hit-speed"] = card["hit-speed"], ["target-type"] = card.target, archetype = "troop", r = card.r, state = "spawning", ["spawn-t"] = SPAWN_DURATION, ["target-id"] = nil, ["atk-timer"] = 0, kx = 0, ky = 0, ["hurt-t"] = 0, splash = (card.splash or 0), projectile = (card.projectile or false), ["aggro-range"] = AGGRO_RANGE, dead = false}
    table.insert(st.units, unit)
    st["next-id"] = (st["next-id"] + 1)
    st["deploy-count"] = (st["deploy-count"] + 1)
    emit(st, {type = "deploy", id = unit.id, card = card_id, team = team, x = wx, y = wy})
    return unit
  else
    return nil
  end
end
local function deploy_building(st, card_id, wx, wy, team)
  local card = cards[card_id]
  if (card and (card.archetype == "building")) then
    local unit = {id = st["next-id"], card = card_id, team = team, x = wx, y = wy, col = 0, row = 0, hp = (card.hp * st["hp-mult"]), maxhp = (card.hp * st["hp-mult"]), dmg = (card.dmg * st["dmg-mult"]), speed = 0, range = card.range, ["hit-speed"] = card["hit-speed"], ["target-type"] = card.target, archetype = "building", r = card.r, state = "idle", ["spawn-t"] = 0, ["target-id"] = nil, ["atk-timer"] = 0, kx = 0, ky = 0, ["hurt-t"] = 0, projectile = (card.projectile or false), buff = card.buff, ["buff-amount"] = (card["buff-amount"] or 0), dead = false}
    table.insert(st.units, unit)
    st["next-id"] = (st["next-id"] + 1)
    st["deploy-count"] = (st["deploy-count"] + 1)
    emit(st, {type = "deploy", id = unit.id, card = card_id, team = team, x = wx, y = wy})
    return unit
  else
    return nil
  end
end
local function cast_spell(st, card_id, wx, wy)
  local card = cards[card_id]
  if (card and (card.archetype == "spell")) then
    if card.dmg then
      splash_damage(st, wx, wy, card.splash, card.dmg, nil)
    else
    end
    if card.heal then
      heal_area(st, wx, wy, card.splash, card.heal)
    else
    end
    emit(st, {type = "spell", card = card_id, x = wx, y = wy})
    st["deploy-count"] = (st["deploy-count"] + 1)
    return true
  else
    return nil
  end
end
local function nearest_bridge(wx)
  local b1 = BRIDGES[1]
  local b2 = BRIDGES[2]
  if (math.abs((wx - b1.col)) < math.abs((wx - b2.col))) then
    return b1
  else
    return b2
  end
end
local function find_target(st, unit)
  local eteam = enemy_team_of(unit)
  local result = nil
  local best_dist = (AGGRO_RANGE * AGGRO_RANGE * TILE * TILE)
  for _, e in ipairs(st.units) do
    if (not e.dead and (e.team == eteam) and ((unit["target-type"] == "all") or ((unit["target-type"] == "ground") and (e.archetype ~= "building")))) then
      local d = dist2(unit.x, unit.y, e.x, e.y)
      if (d < best_dist) then
        result = e
        best_dist = d
      else
      end
    else
    end
  end
  if not result then
    if (unit["target-type"] == "buildings") then
      local b_dist = 999999
      for _, e in ipairs(st.units) do
        if (not e.dead and (e.team == eteam) and (e.archetype == "building")) then
          local d = dist2(unit.x, unit.y, e.x, e.y)
          if (d < b_dist) then
            result = e
            b_dist = d
          else
          end
        else
        end
      end
      for _, t in ipairs(st.towers) do
        if (t.alive and (t.team == eteam)) then
          local d = dist2(unit.x, unit.y, t.x, t.y)
          if (d < b_dist) then
            result = t
            b_dist = d
          else
          end
        else
        end
      end
    else
      local t_dist = 999999
      for _, t in ipairs(st.towers) do
        if (t.alive and (t.team == eteam)) then
          local d = dist2(unit.x, unit.y, t.x, t.y)
          if (d < t_dist) then
            result = t
            t_dist = d
          else
          end
        else
        end
      end
    end
  else
  end
  return result
end
local function path_target(st, unit)
  local target = find_target(st, unit)
  if not target then
    return 0, 0
  else
    local target_row
    if target.row then
      target_row = target.row
    else
      local _, r = world__3egrid(target.x, target.y)
      target_row = r
    end
    local unit_row
    if unit.row then
      unit_row = unit.row
    else
      local _, r = world__3egrid(unit.x, unit.y)
      unit_row = r
    end
    if ((side_of(unit_row) == "bottom") and (target_row < RIVER_Y)) then
      local b = nearest_bridge(unit.x)
      local bx, by = grid__3eworld(b.col, b.row)
      if (dist(unit.x, unit.y, bx, by) < (TILE * 1.5)) then
        return target.x, target.y
      else
        return bx, by
      end
    else
      if ((side_of(unit_row) == "top") and (target_row > RIVER_Y)) then
        local b = nearest_bridge(unit.x)
        local bx, by = grid__3eworld(b.col, b.row)
        if (dist(unit.x, unit.y, bx, by) < (TILE * 1.5)) then
          return target.x, target.y
        else
          return bx, by
        end
      else
        return target.x, target.y
      end
    end
  end
end
local function spawn_projectile(st, sx, sy, target, dmg, team)
  if target then
    table.insert(st.projectiles, {id = st["next-id"], x = sx, y = sy, ["target-id"] = target.id, dmg = dmg, team = team, speed = 300, r = 4, dead = false})
    st["next-id"] = (st["next-id"] + 1)
    return nil
  else
    return nil
  end
end
local function step_projectiles(st, dt)
  for _, p in ipairs(st.projectiles) do
    if not p.dead then
      local target = nil
      for _0, u in ipairs(st.units) do
        if (not u.dead and (u.id == p["target-id"])) then
          target = u
        else
        end
      end
      for _0, t in ipairs(st.towers) do
        if (t.alive and (t.id == p["target-id"])) then
          target = t
        else
        end
      end
      if target then
        local dx = (target.x - p.x)
        local dy = (target.y - p.y)
        local d = math.sqrt(((dx * dx) + (dy * dy)))
        if (d < (target.r + p.r)) then
          apply_damage(st, target, p.dmg, p)
          p["dead"] = true
        else
          p["x"] = (p.x + ((dx * p.speed * dt) / d))
          p["y"] = (p.y + ((dy * p.speed * dt) / d))
        end
      else
        p["dead"] = true
      end
    else
    end
  end
  local live = {}
  for _, p in ipairs(st.projectiles) do
    if not p.dead then
      table.insert(live, p)
    else
    end
  end
  st["projectiles"] = live
  return nil
end
local function get_buff_speed(st, unit)
  local mult = 1.0
  for _, b in ipairs(st.units) do
    if (not b.dead and (b.archetype == "building") and (b.buff == "speed") and (b.team == unit.team)) then
      if (dist2(b.x, b.y, unit.x, unit.y) < ((b.r + unit.r + 20) * (b.r + unit.r + 20))) then
        mult = (mult + b["buff-amount"])
      else
      end
    else
    end
  end
  return mult
end
local function do_attack(st, unit, target)
  if unit.projectile then
    spawn_projectile(st, unit.x, unit.y, target, unit.dmg, unit.team)
  else
    if ((unit.splash or 0) > 0) then
      splash_damage(st, target.x, target.y, unit.splash, unit.dmg, unit.team)
      apply_damage(st, target, unit.dmg, unit)
    else
      apply_damage(st, target, unit.dmg, unit)
    end
  end
  return emit(st, {type = "unit-attack", id = unit.id, x = unit.x, y = unit.y})
end
local function step_building(st, unit, dt)
  if not unit.dead then
    if ((unit["target-type"] == "all") and (unit.dmg > 0)) then
      unit["atk-timer"] = max0(((unit["atk-timer"] or 0) - dt))
      if ((unit["atk-timer"] or 0) <= 0) then
        local target = nil
        local best_d = (unit.range * unit.range * TILE * TILE)
        local all_enemies = append_tables(st.units, st.towers)
        for _, e in ipairs(all_enemies) do
          if (not e.dead and (e.team == enemy_team_of(unit))) then
            local d = dist2(unit.x, unit.y, e.x, e.y)
            if (d < best_d) then
              target = e
              best_d = d
            else
            end
          else
          end
        end
        if target then
          unit["atk-timer"] = unit["hit-speed"]
          if unit.projectile then
            spawn_projectile(st, unit.x, unit.y, target, unit.dmg, unit.team)
          else
            apply_damage(st, target, unit.dmg, unit)
          end
          return emit(st, {type = "tower-shot", x = unit.x, y = unit.y})
        else
          return nil
        end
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
local function step_unit(st, unit, dt)
  if not unit.dead then
    unit["hurt-t"] = max0(((unit["hurt-t"] or 0) - dt))
    unit["kx"] = ((unit.kx or 0) * math.exp((-6 * dt)))
    unit["ky"] = ((unit.ky or 0) * math.exp((-6 * dt)))
    if (unit.state == "spawning") then
      unit["spawn-t"] = max0((unit["spawn-t"] - dt))
      if (unit["spawn-t"] <= 0) then
        unit["state"] = "moving"
      else
      end
    else
    end
    if (unit.archetype == "building") then
      return step_building(st, unit, dt)
    else
      local target = find_target(st, unit)
      if target then
        local tdx = (target.x - unit.x)
        local tdy = (target.y - unit.y)
        local td = math.sqrt(((tdx * tdx) + (tdy * tdy)))
        local range_pixels = (unit.range * TILE)
        if (td <= (range_pixels + target.r)) then
          unit["state"] = "attacking"
          unit["atk-timer"] = max0(((unit["atk-timer"] or 0) - dt))
          if ((unit["atk-timer"] or 0) <= 0) then
            unit["atk-timer"] = unit["hit-speed"]
            return do_attack(st, unit, target)
          else
            return nil
          end
        else
          unit["state"] = "moving"
          local wx, wy = path_target(st, unit)
          local dx = (wx - unit.x)
          local dy = (wy - unit.y)
          local d = math.sqrt(((dx * dx) + (dy * dy)))
          if (d > 1) then
            local es = (unit.speed * get_buff_speed(st, unit))
            unit["x"] = clamp((unit.x + ((dx * es * dt) / d)), ( - ARENA_W), ARENA_W)
            unit["y"] = clamp((unit.y + ((dy * es * dt) / d)), ( - ARENA_H), ARENA_H)
            local c, r = world__3egrid(unit.x, unit.y)
            unit["col"] = c
            unit["row"] = r
            return nil
          else
            return nil
          end
        end
      else
        return nil
      end
    end
  else
    return nil
  end
end
local function step_towers(st, dt)
  for _, t in ipairs(st.towers) do
    if t.alive then
      t["atk-timer"] = max0(((t["atk-timer"] or 0) - dt))
      if ((t["atk-timer"] or 0) <= 0) then
        local target = nil
        local best_d = (t.range * t.range * TILE * TILE)
        local all_enemies = append_tables(st.units, st.towers)
        for _0, e in ipairs(all_enemies) do
          if (not e.dead and (e.team == enemy_team_of(t))) then
            local d = dist2(t.x, t.y, e.x, e.y)
            if (d < best_d) then
              target = e
              best_d = d
            else
            end
          else
          end
        end
        if target then
          t["atk-timer"] = t["hit-speed"]
          if t.projectile then
            spawn_projectile(st, t.x, t.y, target, t.dmg, t.team)
          else
            apply_damage(st, target, t.dmg, t)
          end
          emit(st, {type = "tower-shot", x = t.x, y = t.y})
        else
        end
      else
      end
    else
    end
  end
  return nil
end
local function auto_spawn_enemy(st)
  if (#st.queue > 0) then
    local card_id = st.queue[1]
    local card = cards[card_id]
    local and_77_ = card
    if and_77_ then
      local _78_
      if st["god-mode"] then
        _78_ = 0
      else
        _78_ = card.cost
      end
      and_77_ = (st.elixir >= _78_)
    end
    if and_77_ then
      local col = (4 + (math.random() * 24))
      local row = (1 + (math.random() * 6))
      local wx, wy = grid__3eworld(col, row)
      st["elixir"] = (st.elixir - card.cost)
      if (card.archetype == "troop") then
        deploy_unit(st, card_id, wx, wy, "top")
      else
        if (card.archetype == "building") then
          deploy_building(st, card_id, wx, wy, "top")
        else
          if (card.archetype == "spell") then
            cast_spell(st, card_id, wx, wy)
          else
          end
        end
      end
      local queue = st.queue
      table.remove(queue, 1)
      table.insert(queue, card_id)
      st["queue"] = queue
      return nil
    else
      return nil
    end
  else
    return nil
  end
end
local function check_win(st)
  for _, t in ipairs(st.towers) do
    if ((t.type == "king") and not t.alive) then
      local winner
      if (t.team == "bottom") then
        winner = "top"
      else
        winner = "bottom"
      end
      st["winner"] = winner
      st["phase"] = "gameover"
      emit(st, {type = "gameover", winner = winner})
    else
    end
  end
  return nil
end
local function toggle_pause(st)
  st["paused"] = not st.paused
  return nil
end
local function set_speed_mult(st, mult)
  st["speed-mult"] = clamp(mult, 0.1, 5.0)
  return nil
end
local function set_dmg_mult(st, mult)
  st["dmg-mult"] = clamp(mult, 0.1, 10.0)
  return nil
end
local function set_hp_mult(st, mult)
  st["hp-mult"] = clamp(mult, 0.1, 10.0)
  return nil
end
local function toggle_god_mode(st)
  st["god-mode"] = not st["god-mode"]
  if st["god-mode"] then
    st["elixir"] = ELIXIR_CAP
    return nil
  else
    return nil
  end
end
local function toggle_auto_spawn(st)
  st["auto-spawn"] = not st["auto-spawn"]
  return nil
end
local function reset_arena(st)
  st["units"] = {}
  st["projectiles"] = {}
  st["effects"] = {}
  st["elixir"] = ELIXIR_START
  st["t"] = 0
  st["winner"] = nil
  st["kill-count"] = 0
  st["deploy-count"] = 0
  st["score"] = {player = 0, enemy = 0}
  st["paused"] = false
  build_towers(st)
  build_hand(st)
  return emit(st, {type = "reset"})
end
local function step_arena(st, dt)
  if not st.paused then
    local sdt = (dt * st["speed-mult"])
    st["t"] = (st.t + sdt)
    if st["god-mode"] then
      st["elixir"] = ELIXIR_CAP
    else
      st["elixir-timer"] = (st["elixir-timer"] + sdt)
      if (st["elixir-timer"] >= ELIXIR_TICK) then
        st["elixir-timer"] = (st["elixir-timer"] - ELIXIR_TICK)
        local _88_
        if st["double-elixir"] then
          _88_ = 2
        else
          _88_ = 1
        end
        st["elixir"] = math.min(ELIXIR_CAP, (st.elixir + _88_))
      else
      end
    end
    if st["auto-spawn"] then
      st["auto-timer"] = ((st["auto-timer"] or 0) + sdt)
      if ((st["auto-timer"] or 0) >= 3.0) then
        st["auto-timer"] = 0
        auto_spawn_enemy(st)
      else
      end
    else
    end
    for _, u in ipairs(st.units) do
      step_unit(st, u, sdt)
    end
    step_towers(st, sdt)
    step_projectiles(st, sdt)
    local live_units = {}
    for _, u in ipairs(st.units) do
      if not u.dead then
        table.insert(live_units, u)
      else
      end
    end
    st["units"] = live_units
    check_win(st)
  else
  end
  return st.events
end
local function step(st, dt)
  st["events"] = {}
  if (st.mode == "arena") then
    return step_arena(st, dt)
  else
    return st.events
  end
end
return {cards = cards, ["tower-types"] = tower_types, ["deck-order"] = deck_order, tile = TILE, ["grid-w"] = GRID_W, ["grid-h"] = GRID_H, ["arena-w"] = ARENA_W, ["arena-h"] = ARENA_H, ["river-y"] = RIVER_Y, bridges = BRIDGES, ["elixir-tick"] = ELIXIR_TICK, ["elixir-cap"] = ELIXIR_CAP, ["elixir-start"] = ELIXIR_START, ["new-state"] = new_state, ["build-hand"] = build_hand, ["build-towers"] = build_towers, ["play-card"] = play_card, ["deploy-unit"] = deploy_unit, ["deploy-building"] = deploy_building, ["cast-spell"] = cast_spell, step = step, ["toggle-pause"] = toggle_pause, ["set-speed-mult"] = set_speed_mult, ["set-dmg-mult"] = set_dmg_mult, ["set-hp-mult"] = set_hp_mult, ["toggle-god-mode"] = toggle_god_mode, ["toggle-auto-spawn"] = toggle_auto_spawn, ["reset-arena"] = reset_arena, ["grid->world"] = grid__3eworld, ["world->grid"] = world__3egrid, ["side-of"] = side_of, ["splash-damage"] = splash_damage, ["heal-area"] = heal_area, ["spawn-projectile"] = spawn_projectile, ["append-tables"] = append_tables}
