local M = {}

M.read_key = function()
  return vim.fn.keytrans(vim.fn.getcharstr())
end

return M
