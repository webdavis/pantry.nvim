local M = {}

M.of = function(_, keys, leader)
  return keys[1] == leader and "now" or "pause"
end

return M
