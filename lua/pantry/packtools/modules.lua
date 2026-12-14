local M = {}

M.index = function(listing)
  local index = {}
  for _, held in ipairs(listing) do
    for _, name in ipairs(held.modules) do
      index[name] = held.plugin
    end
  end
  return index
end

M.owner = function(index, name)
  return index[name]
end

return M
