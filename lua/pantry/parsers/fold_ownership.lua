local M = {}

local retained = function(saved, current, expected)
  if current == expected then
    return saved
  end
end

M.transition = function(saved, current, applied, leaving)
  if not leaving and current == applied then
    return nil, saved
  end
  local expected, replacement = applied, saved
  if not leaving then
    expected, replacement = saved, applied
  end
  local owner = retained(saved, current, expected)
  if owner ~= nil then
    return replacement, owner
  end
end

M.inherit = function(saved, current, applied, parked)
  if not parked then
    return retained(saved, current, applied)
  end
end

return M
