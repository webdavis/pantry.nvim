local M = {}

M.across = function(stops)
  return { stops[1], stops[#stops] }
end

return M
