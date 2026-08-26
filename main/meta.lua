local M = {}
M["has-sys"] = function()
  return (sys and (sys.save ~= nil))
end
M.load = function()
  if M["has-sys"]() then
    local result = {pcall(sys.load, sys.get_save_file("nova_groove", "meta"))}
    local ok = result[1]
    local data = result[2]
    if (ok and (type(data) == "table")) then
      return {sp = (data.sp or 0), best = (data.best or 0), runs = (data.runs or 0)}
    else
      return {sp = 0, best = 0, runs = 0}
    end
  else
    return {sp = 0, best = 0, runs = 0}
  end
end
M.save = function(meta)
  if M["has-sys"]() then
    pcall(sys.save, sys.get_save_file("nova_groove", "meta"), meta)
  else
  end
  return meta
end
M.earn = function(meta, sp, stage)
  meta.sp = (meta.sp + sp)
  meta.runs = (meta.runs + 1)
  if (stage > meta.best) then
    meta.best = stage
  else
  end
  return M.save(meta)
end
M["bonus-maxhp"] = function(meta)
  return math.min(5, math.floor(((meta.sp or 0) / 5)))
end
return M
