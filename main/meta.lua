local function has_sys()
  return ((sys ~= nil) and (sys.save ~= nil))
end
local function load()
  if has_sys() then
    local ok, data = pcall(sys.load, sys.get_save_file("nova_groove", "meta"))
    if (ok and (type(data) == "table")) then
      return {sp = (data.sp or 0), best = (data.best or 0), runs = (data.runs or 0)}
    else
      return {sp = 0, best = 0, runs = 0}
    end
  else
    return {sp = 0, best = 0, runs = 0}
  end
end
local function save(meta)
  if has_sys() then
    pcall(sys.save, sys.get_save_file("nova_groove", "meta"), meta)
  else
  end
  return meta
end
local function earn(meta, sp, stage)
  meta["sp"] = (meta.sp + sp)
  meta["runs"] = (meta.runs + 1)
  if (stage > meta.best) then
    meta["best"] = stage
  else
  end
  return save(meta)
end
local function bonus_maxhp(meta)
  return math.min(5, math.floor(((meta.sp or 0) / 5)))
end
return {load = load, save = save, earn = earn, bonus_maxhp = bonus_maxhp}
