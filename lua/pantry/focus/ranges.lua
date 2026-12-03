local M = {}

M.select = function(chain, start, level, delta)
  level = math.min(level or start, #chain)
  if delta then
    level = math.max(1, math.min(level + delta, #chain))
  end
  return chain[level], level
end

M.changed = function(old, new)
  return not old or old.buf ~= new.buf or old.first ~= new.first or old.last ~= new.last
end

M.dim_bounds = function(lit, top, bottom)
  return math.min(bottom, lit.first - 1), math.max(top, lit.last + 1)
end

return M
