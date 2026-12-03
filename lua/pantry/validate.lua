local M = {}

M.strings = function(value)
  return vim.islist(value) and vim.iter(value):all(function(item)
    return type(item) == "string"
  end)
end

M.argv = function(value)
  return M.strings(value) and #value > 0
end

return M
