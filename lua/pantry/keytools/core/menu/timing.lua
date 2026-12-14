local M = {}

M.of = function(_, keys, leader)
  return (keys[1] == leader or #keys ~= 1) and "now" or "pause"
end

return M
