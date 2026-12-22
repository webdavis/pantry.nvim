local M = {}

M.side = function(width)
  return width >= 80 and "right" or "below"
end

return M
