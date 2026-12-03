local M = {}

M.position = function(at)
  return at.row * 0x80000000 + at.col
end

M.row = function(at)
  return at.row
end

return M
