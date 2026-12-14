local M = {}

M.read_key = function()
  return vim.fn.keytrans(vim.fn.getcharstr())
end

M.waiting = function()
  return vim.fn.getchar(1) ~= 0
end

return M
