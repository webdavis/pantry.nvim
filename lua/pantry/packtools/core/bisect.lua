local M = {}

M.rolled = function(suspects)
  return vim.list_slice(suspects, 1, math.ceil(#suspects / 2))
end

M.narrow = function(suspects, answer)
  return M.rolled(suspects)
end

return M
