local M = {}

M.typed = function(key)
  return vim.fn.keytrans(vim.keycode(key))
end

return M
