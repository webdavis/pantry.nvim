local M = {}

M.field = function(module, field)
  return require(module)[field]
end

M.schema = function(module, field)
  local values = {}
  for key, entry in pairs(require(module)[field]) do
    values[key] = entry.default
  end
  return values
end

return M
