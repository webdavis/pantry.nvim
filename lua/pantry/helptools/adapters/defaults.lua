local M = {}

M.field = function(module, field)
  return require(module)[field]
end

return M
