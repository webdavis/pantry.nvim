local M = {}

local order = { "lnum", "col", "end_lnum", "end_col", "_extmark_id" }

local earlier = function(a, b, direction)
  if a.col ~= b.col then
    return (a.col - b.col) * direction < 0
  end
  for _, field in ipairs(order) do
    local first, second = a.diagnostic[field] or 0, b.diagnostic[field] or 0
    if first ~= second then
      return (first - second) * direction < 0
    end
  end
  return false
end

local step = function(candidates, row, col, direction, line_count, wrap)
  local found, distance
  for _, candidate in ipairs(candidates) do
    local ahead = (candidate.row - row) * direction
    if ahead < 0 then
      ahead = wrap and ahead % line_count or nil
    elseif ahead == 0 and (math.min(candidate.col, candidate.last_col) - col) * direction <= 0 then
      ahead = wrap and line_count or nil
    end
    if ahead and (not distance or ahead < distance or (ahead == distance and earlier(candidate, found, direction))) then
      found, distance = candidate, ahead
    end
  end
  return found
end

M.target = function(candidates, from, direction, count, line_count, wrap)
  local row, col = from[1], from[2]
  local target
  for _ = 1, count do
    local found = step(candidates, row, col, direction, line_count, wrap)
    if not found then
      break
    end
    target = found
    row, col = found.resume_row or found.row, found.resume_col or found.col
  end
  return target
end

return M
