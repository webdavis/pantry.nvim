local M = {}

M.rolled = function(suspects)
  return vim.list_slice(suspects, 1, math.ceil(#suspects / 2))
end

M.narrow = function(suspects, answer)
  local rolled = M.rolled(suspects)
  return answer == "good" and rolled or vim.list_slice(suspects, #rolled + 1)
end

return M
