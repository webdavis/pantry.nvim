local M = {}

M.of = function(node)
  local first, _, last, last_column = node:range()
  return { lines = (last_column == 0 and last or last + 1) - first }
end

return M
