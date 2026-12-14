local M = {}

local rank = { most = 1, rarely = 2, never = 3 }

M.rows = function(rows, order)
  local ordered = { unpack(rows) }
  table.sort(ordered, function(a, b)
    if order.groups and a.group ~= b.group then
      return rank[a.group] < rank[b.group]
    end
    return a.key < b.key
  end)
  return ordered
end

return M
