local FIELDS = { commands = "name", settings = "path", functions = "name" }

local M = {}

M.lists = function(data)
  local lists = {}
  for kind, field in pairs(FIELDS) do
    lists[kind] = vim.tbl_map(function(row)
      return row[field]
    end, data[kind] or {})
  end
  return lists
end

M.rebuilt = function(stored, lists)
  return { previous = stored and stored.current, current = lists }
end

M.new = function(stored)
  local new = {}
  for kind in pairs(FIELDS) do
    local before = {}
    for _, name in ipairs(stored.previous[kind]) do
      before[name] = true
    end
    new[kind] = vim.tbl_filter(function(name)
      return not before[name]
    end, stored.current[kind])
  end
  return new
end

return M
