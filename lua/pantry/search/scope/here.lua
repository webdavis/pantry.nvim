local order = require("pantry.search.order").position
local treesitter = require("pantry.treesitter")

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
  local ranges = treesitter.ancestor_ranges(parser, function()
    return cursor.row, cursor.col
  end, false)
  return M.enclosing(ranges)
end

return M
