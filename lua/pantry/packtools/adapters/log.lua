local M = {}

M.path = function()
  return vim.fn.stdpath("log") .. "/nvim-pack.log"
end

M.lines = function(path)
  return vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
end

return M
