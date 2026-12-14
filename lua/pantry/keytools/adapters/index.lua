local M = {}

M.lines = function()
  return vim.fn.readfile(vim.env.VIMRUNTIME .. "/doc/index.txt")
end

return M
