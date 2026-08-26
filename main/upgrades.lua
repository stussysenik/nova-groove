local M = {}
M.POOL = {{id = "power", name = "POWER MOVE", desc = "+1 attack damage"}, {id = "swift", name = "FAST FEET", desc = "+12% move speed"}, {id = "reach", name = "STAGE PRESENCE", desc = "+18% attack radius"}, {id = "vitality", name = "ENCORE VITALITY", desc = "+1 max HP, heal 1"}, {id = "magnet", name = "FAN MAGNET", desc = "+45 gem pickup range"}, {id = "tempo", name = "DOUBLE TIME", desc = "+33% on-beat window"}, {id = "thorns", name = "COUNTER SPIN", desc = "attackers take 1 damage"}, {id = "greed", name = "HEADLINER", desc = "gems worth +1 XP"}, {id = "vamp", name = "CROWD SURGE", desc = "kills heal you faster"}, {id = "dashdmg", name = "SLIDE TACKLE", desc = "dash damages enemies"}}
M.MAX = {power = 6, swift = 5, reach = 5, vitality = 4, magnet = 4, tempo = 3, thorns = 2, greed = 3, vamp = 2, dashdmg = 1}
M.available = function(up)
  local out = {}
  for _, def in ipairs(M.POOL) do
    if ((up[def.id] or 0) < M.MAX[def.id]) then
      table.insert(out, def)
    else
    end
  end
  return out
end
M.roll = function(up, _3frng)
  local _3frng0 = (_3frng or math.random)
  local pool = M.available(up)
  local offers = {}
  for _ = 1, 3 do
    local function _2_()
      return pool
    end
    if (_2_ == 0) then
      __fnl_global__break()
    else
    end
    local i
    local function _4_()
      return pool
    end
    i = _3frng0(_4_())
    table.insert(offers, pool[i])
    table.remove(pool, i)
  end
  return offers
end
M.apply = function(p, def)
  p.up[def.id] = ((p.up[def.id] or 0) + 1)
  if (def.id == "vitality") then
    p.maxhp = (p.maxhp + 1)
    p.hp = math.min((p.hp + 1), p.maxhp)
  else
  end
  if (def.id == "magnet") then
    p.magnet = (p.magnet + 45)
    return nil
  else
    return nil
  end
end
return M
