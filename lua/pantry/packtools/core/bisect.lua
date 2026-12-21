local M = {}

M.rolled = function(suspects)
  return vim.list_slice(suspects, 1, math.ceil(#suspects / 2))
end

return M
