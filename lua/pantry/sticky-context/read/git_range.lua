local M = {}

local coordinates = function(hunk)
  local old, removed, new, added = unpack(hunk)
  return removed == 0 and old + 1 or old, removed, added == 0 and new + 1 or new, added
end

local border = function(hunks, row)
  local offset = 0
  for _, hunk in ipairs(hunks) do
    local old, removed, new, added = coordinates(hunk)
    if row < new then
      break
    end
    if row < new + added then
      return old, old + removed - 1, hunk
    end
    offset = old + removed - new - added
  end
  return row + offset, row + offset
end

local overlap = function(first, last, start, count)
  return math.max(0, math.min(last, start + count - 1) - math.max(first, start) + 1)
end

M.of = function(first, last, hunks, find_function)
  local first_from, first_to, first_hunk = border(hunks, first)
  local last_from, last_to, last_hunk = border(hunks, last)
  if first_hunk and first_hunk == last_hunk then
    if first_from > first_to then
      return nil, nil, last - first + 1, 0
    end
    return nil
  end
  if first_from > first_to or last_from > last_to then
    return nil
  end
  local old_first, old_last = find_function(first_from, first_to, last_from, last_to)
  if not old_first then
    return nil
  end
  local added, removed = 0, 0
  for _, hunk in ipairs(hunks) do
    local old, gone, new, fresh = coordinates(hunk)
    local inside_old = overlap(old_first, old_last, old, gone)
    local inside_new = overlap(first, last, new, fresh)
    if gone > 0 and fresh > 0 and inside_old + inside_new > 0 and (inside_old ~= gone or inside_new ~= fresh) then
      return old_first, old_last
    end
    added = added + inside_new
    removed = removed + inside_old
  end
  return old_first, old_last, added, removed
end

return M
