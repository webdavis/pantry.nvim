local M = {}

M.count = function(rows)
  local count = 0
  for _, row in ipairs(rows) do
    count = count + (row.commits and 1 or 0)
  end
  return count
end

return M
