local rows = require("pantry.rows")

local M = {}

local aligned_peer = function(siblings, start)
  for _, peer in ipairs(siblings) do
    if peer[1] ~= start[1] and peer[2] == start[2] then
      return true
    end
  end
  return false
end

M.at_level = function(start, parent, peers, direction, count)
  if parent[1] == start[1] and parent[2] == start[2] and not aligned_peer(peers, start) then
    return false
  end

  local found = {}
  for _, peer in ipairs(peers) do
    found[#found + 1] = peer[1]
  end
  return true, rows.step(found, start[1], direction, count)
end

return M
