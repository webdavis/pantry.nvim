local M = {}

M.count = function(rows)
  local count = 0
  for _, row in ipairs(rows) do
    count = count + (row.commits and 1 or 0)
  end
  return count
end

M.due = function(last, now, mode)
  return mode ~= false and (last == nil or now - last >= 86400)
end

return M
