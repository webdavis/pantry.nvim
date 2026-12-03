local M = {}

M.of = function(first, last, hunks)
  local first_old, last_old
  local added, removed = 0, 0
  local old_next, new_next = 1, 1
  local include = function(from, to)
    if from <= to then
      first_old = first_old or from
      last_old = to
    end
  end
  local unchanged = function(until_line)
    local offset = old_next - new_next
    include(math.max(first, new_next) + offset, until_line + offset)
  end
  for _, hunk in ipairs(hunks) do
    local old, gone, new, fresh = unpack(hunk)
    local old_start = gone == 0 and old + 1 or old
    local new_start = fresh == 0 and new + 1 or new
    if new_start > last then
      break
    end
    unchanged(new_start - 1)
    if fresh == 0 then
      if new_start > first then
        removed = removed + gone
        include(old_start, old_start + gone - 1)
      end
    else
      local from = math.max(first, new_start)
      local to = math.min(last, new_start + fresh - 1)
      if from <= to then
        local old_from = old_start + math.floor((from - new_start) * gone / fresh)
        local old_end = old_start + math.floor((to - new_start + 1) * gone / fresh)
        added = added + to - from + 1
        removed = removed + old_end - old_from
        include(old_from, old_end - 1)
      end
    end
    old_next, new_next = old_start + gone, new_start + fresh
  end
  unchanged(last)
  return first_old, last_old, added, removed
end

return M
