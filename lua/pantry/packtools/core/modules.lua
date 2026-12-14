local M = {}

M.index = function(listing)
  local index = {}
  for _, held in ipairs(listing) do
    for _, name in ipairs(held.modules) do
      index[name] = index[name] or held.plugin
    end
  end
  return index
end

M.owner = function(index, name)
  repeat
    if index[name] then
      return index[name]
    end
    name = name:match("^(.+)%.[^.]+$")
  until not name
end

return M
