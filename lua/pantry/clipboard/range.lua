local M = {}

M.between = function(from, to, regtype)
  if regtype == "V" then
    return { from = { from[2], 0 }, to = { to[2], 0 }, regtype = regtype }
  end
  return { from = { from[2], from[3] - 1 }, to = { to[2], to[3] - 1 }, regtype = regtype }
end

return M
