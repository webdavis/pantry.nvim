local M = {}

M.of_pinned = function(pinned)
  local labels = {}
  for index, scope in ipairs(pinned) do
    labels[index] = tostring(scope.distance)
  end
  return labels
end

M.of_hidden = function(hidden)
  return hidden > 0 and "+" .. hidden or ""
end

return M
