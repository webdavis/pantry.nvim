local M = {}

M.of = function(_, keys, leader)
  return (keys[1] == leader or #keys >= 2) and "now" or "pause"
end

return M
