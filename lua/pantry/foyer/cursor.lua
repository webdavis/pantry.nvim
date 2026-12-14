local M = {}

M.snap = function(lines, from, to)
  local before, after
  for _, line in ipairs(lines) do
    if line <= to then
      before = line
    end
    if line >= to and not after then
      after = line
    end
  end
  if to < from then
    return before or after
  end
  return after or before
end

M.nearest = function(lines, line)
  local best
  for _, candidate in ipairs(lines) do
    local distance = best and math.abs(best - line)
    if
      not best
      or math.abs(candidate - line) < distance
      or (math.abs(candidate - line) == distance and candidate > best)
    then
      best = candidate
    end
  end
  return best
end

M.topline = function(line, room)
  return line <= room and 1 or line - room + 1
end

return M
