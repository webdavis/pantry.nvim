local M = {}

local folder = vim.fn.getcwd() .. "/deps/parsers"

M.use = function()
  vim.opt.runtimepath:append(folder)
end

return M
