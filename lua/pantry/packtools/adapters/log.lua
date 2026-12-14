local M = {}

M.path = function()
  return vim.fn.stdpath("log") .. "/nvim-pack.log"
end

M.lines = function(path)
  return vim.fn.readfile(path)
end

return M
