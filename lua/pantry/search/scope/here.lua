local order = require("pantry.search.order").position

local M = {}

M.enclosing = function(ranges)
  for _, range in ipairs(ranges) do
    if range[3] > range[1] then
      return range
    end
  end
end

M.inside = function(matches, range)
  local from = vim.list.bisect(matches, { row = range[1], col = range[2] }, { key = order })
  local past = vim.list.bisect(matches, { row = range[3], col = range[4] }, { key = order })
  return vim.list_slice(matches, from, past - 1)
end

M.around = function(buf, cursor)
  local parser = vim.treesitter.get_parser(buf, nil, { error = false })
  if not parser then
    return nil
  end
  parser:parse()
  local node = parser:named_node_for_range({ cursor.row, cursor.col, cursor.row, cursor.col })
  local ranges = {}
  while node and node:parent() do
    table.insert(ranges, { node:range() })
    node = node:parent()
  end
  return M.enclosing(ranges)
end

return M
