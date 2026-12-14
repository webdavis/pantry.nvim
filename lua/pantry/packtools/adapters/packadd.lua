local M = {}

M.load = function(entry)
  vim.cmd.packadd({ entry.name, bang = vim.v.vim_did_init == 0 })
end

return M
